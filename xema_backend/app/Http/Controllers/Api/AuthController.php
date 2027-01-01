<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Models\Wallet;
use App\Services\FirebaseAuthAdminService;
use App\Services\TransactionPin;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

class AuthController extends Controller
{
    /**
     * Sinkronisasi akun Firebase (Email/Password atau Google Sign-In) ke tabel users & wallets MySQL.
     */
    public function firebaseSync(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'firebase_id_token' => 'required|string|max:8192',
            'pin' => ['nullable', 'string', 'regex:/^[0-9]{6}$/D'],
            'name' => 'nullable|string|max:255',
            'phone' => 'nullable|string|max:20',
            'auth_provider' => 'nullable|string|in:email,google',
            'fcm_token' => 'nullable|string',
            'birth_date' => 'nullable|date',
            'address' => 'nullable|string',
            'latitude' => 'nullable|numeric',
            'longitude' => 'nullable|numeric',
        ]);

        $apiKey = config('services.firebase.auth_api_key');
        abort_unless(is_string($apiKey) && $apiKey !== '', 503, 'Verifikasi Firebase belum dikonfigurasi.');

        try {
            $response = Http::connectTimeout(5)->timeout(12)
                ->withQueryParameters(['key' => $apiKey])
                ->post('https://identitytoolkit.googleapis.com/v1/accounts:lookup', [
                    'idToken' => $validated['firebase_id_token'],
                ]);
        } catch (ConnectionException) {
            abort(503, 'Firebase belum bisa dijangkau.');
        }

        abort_if($response->serverError() || $response->status() === 429, 503, 'Firebase belum bisa dijangkau.');
        $identity = $response->json('users.0');
        abort_unless($response->successful() && is_array($identity) && ! empty($identity['localId']) && ! empty($identity['email']), 401, 'Sesi Firebase tidak valid.');
        $uid = $identity['localId'];
        $email = strtolower($identity['email']);
        $otpVerified = Cache::has('xema_signup_verified:'.$email);
        abort_unless(($identity['emailVerified'] ?? false) === true || $otpVerified, 403, 'Verifikasi email terlebih dahulu.');
        $sessionUser = $request->bearerToken() ? auth('sanctum')->user() : null;

        $result = DB::transaction(function () use ($validated, $uid, $email, $sessionUser) {
            $user = User::where('firebase_uid', $uid)->lockForUpdate()->first();

            if (! $user) {
                $user = User::where('email', $email)->lockForUpdate()->first();
                abort_if($user && $user->firebase_uid && $user->firebase_uid !== $uid, 409, 'Email terikat ke akun lain.');
            }

            abort_if($user && $user->role !== 'user', 403, 'Akun ini tidak dapat dipakai di aplikasi Xema.');
            $hasSession = $user && $user->firebase_uid === $uid && $sessionUser?->id === $user->id && $user->pin_hash;
            $pin = $validated['pin'] ?? null;
            if (! $user?->pin_hash && $pin === null) {
                return ['status' => 'pin_setup'];
            }

            $user ??= new User([
                'name' => explode('@', $email)[0],
                'email' => $email,
                'role' => 'user',
            ]);

            $profile = collect($validated)->only([
                'name', 'phone', 'auth_provider', 'fcm_token', 'birth_date',
                'address', 'latitude', 'longitude',
            ])->filter(fn ($value) => $value !== null)->all();

            if (! empty($profile['phone'])) {
                $normalizedPhone = $this->normalizePhone((string) $profile['phone']);
                if ($normalizedPhone !== '') {
                    $profile['phone'] = $normalizedPhone;
                    abort_if(
                        $this->findUserByNormalizedPhone($normalizedPhone, $user->id) !== null,
                        422,
                        'Nomor HP Anda sudah terdaftar pada akun lain. Silakan masuk di halaman Login.'
                    );
                }
            }

            $user->fill($profile);
            $user->firebase_uid = $uid;
            $user->email_verified_at ??= now();
            $settingUpPin = ! $user->pin_hash && $pin !== null;
            if ($settingUpPin) {
                $user->pin_hash = Hash::make($pin);
            }
            $user->save();
            if ($settingUpPin) {
                $user->tokens()->delete();
            }

            Wallet::firstOrCreate(
                ['user_id' => $user->id],
                ['balance' => 0, 'xema_points' => 0, 'gold_grams' => 0]
            );

            return [
                'user' => $user->load('wallet'),
                'token' => $hasSession ? null : $user->createToken('xema-mobile')->plainTextToken,
            ];
        }, 3);

        if (isset($result['status'])) {
            return response()->json($result, 409);
        }

        return response()->json([
            'status' => 'success',
            'message' => 'Sinkronisasi akun Firebase berhasil.',
            'token' => $result['token'],
            'user' => $result['user'],
        ]);
    }

    /**
     * Login langsung menggunakan email & password database (berguna juga untuk testing Postman).
     */
    public function login(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => 'required|email',
            'password' => 'required|string',
            'fcm_token' => 'nullable|string',
        ]);

        $user = User::with('wallet')->where('email', $validated['email'])->first();

        if (! $user || empty($user->password) || ! Hash::check($validated['password'], $user->password)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Email atau password tidak sesuai.',
            ], 401);
        }

        if (! empty($validated['fcm_token'])) {
            $user->update(['fcm_token' => $validated['fcm_token']]);
        }

        $token = $user->createToken('xema-mobile')->plainTextToken;

        return response()->json([
            'status' => 'success',
            'message' => 'Login berhasil.',
            'token' => $token,
            'user' => $user,
        ]);
    }

    public function me(Request $request): JsonResponse
    {
        $user = $request->user()->load('wallet');

        return response()->json([
            'status' => 'success',
            'user' => $user,
        ]);
    }

    public function updateProfile(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => 'nullable|string|max:120',
            'ktp_number' => 'nullable|string|max:24',
            'clear_ktp' => 'nullable|boolean',
            'avatar_base64' => 'nullable|string|max:2000000',
            'clear_avatar' => 'nullable|boolean',
            'ktp_photo_base64' => 'nullable|string|max:2000000',
            'ktp_file_name' => 'nullable|string|max:120',
            'clear_ktp_photo' => 'nullable|boolean',
        ]);

        $user = $request->user();
        $updates = [];

        if (isset($validated['name']) && trim($validated['name']) !== '') {
            $updates['name'] = trim($validated['name']);
        }

        if (! empty($validated['clear_ktp'])) {
            $updates['ktp_number'] = null;
        } elseif (array_key_exists('ktp_number', $validated)) {
            $digits = preg_replace('/\D/', '', (string) ($validated['ktp_number'] ?? ''));
            if ($digits === '') {
                $updates['ktp_number'] = null;
            } elseif (strlen($digits) === 16) {
                $updates['ktp_number'] = trim(chunk_split($digits, 4, ' '));
            } else {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Nomor KTP harus terdiri dari 16 digit angka.',
                ], 422);
            }
        }

        if (! empty($validated['clear_avatar'])) {
            $updates['avatar_base64'] = null;
        } elseif (! empty($validated['avatar_base64'])) {
            $decodedAvatar = base64_decode($validated['avatar_base64'], true);
            if ($decodedAvatar === false) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Format foto profil tidak valid.',
                ], 422);
            }
            $updates['avatar_base64'] = $validated['avatar_base64'];
        }

        if (! empty($validated['clear_ktp_photo'])) {
            $updates['ktp_photo_base64'] = null;
            $updates['ktp_file_name'] = null;
        } elseif (! empty($validated['ktp_photo_base64'])) {
            $decodedKtp = base64_decode($validated['ktp_photo_base64'], true);
            if ($decodedKtp === false) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Format foto KTP tidak valid.',
                ], 422);
            }
            $updates['ktp_photo_base64'] = $validated['ktp_photo_base64'];
            if (! empty($validated['ktp_file_name'])) {
                $updates['ktp_file_name'] = trim($validated['ktp_file_name']);
            }
        }

        if (! empty($updates)) {
            $user->update($updates);
        }

        return response()->json([
            'status' => 'success',
            'user' => $user->fresh('wallet'),
        ]);
    }

    public function verifyPin(Request $request, TransactionPin $transactionPin): JsonResponse
    {
        $validated = $request->validate([
            'pin' => ['required', 'string', 'regex:/^[0-9]{6}$/D'],
        ]);

        $transactionPin->verify($request->user(), $validated['pin']);

        return response()->json(['status' => 'success']);
    }

    public function updatePin(Request $request, TransactionPin $transactionPin): JsonResponse
    {
        $validated = $request->validate([
            'current_pin' => ['required', 'string', 'regex:/^[0-9]{6}$/D'],
            'new_pin' => ['required', 'string', 'regex:/^[0-9]{6}$/D', 'different:current_pin'],
        ]);

        DB::transaction(function () use ($request, $validated, $transactionPin) {
            $user = User::whereKey($request->user()->id)->lockForUpdate()->firstOrFail();
            $transactionPin->verify($user, $validated['current_pin']);
            $user->update(['pin_hash' => Hash::make($validated['new_pin'])]);
        });

        return response()->json(['status' => 'success']);
    }

    private function dispatchEmailOtp(string $cacheKey, string $email, string $subject, string $purpose): JsonResponse
    {
        $otp = (string) random_int(100000, 999999);
        Cache::put($cacheKey, Hash::make($otp), now()->addMinutes(10));

        try {
            Mail::raw(
                "Kode OTP {$purpose} Xema kamu adalah: {$otp}\n\nBerlaku selama 10 menit. Jangan bagikan kode ini kepada siapa pun.",
                function ($message) use ($email, $subject) {
                    $message->to($email)->subject($subject);
                }
            );
        } catch (\Throwable $e) {
            Log::warning("Gagal mengirim email OTP {$purpose}", [
                'email' => $email,
                'error' => $e->getMessage(),
            ]);

            return response()->json([
                'status' => 'error',
                'message' => 'Gagal mengirim OTP ke email. Periksa konfigurasi MAIL di server.',
            ], 503);
        }

        return response()->json([
            'status' => 'success',
            'message' => "Kode OTP 6 digit telah dikirim ke {$email}.",
        ]);
    }

    public function sendSignupOtp(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => ['required', 'email'],
            'phone' => ['nullable', 'string', 'max:20'],
        ]);

        $email = strtolower(trim($validated['email']));
        $emailRegistered = User::whereRaw('LOWER(email) = ?', [$email])->exists();

        $normalizedPhone = $this->normalizePhone((string) ($validated['phone'] ?? ''));
        $phoneRegistered = strlen($normalizedPhone) >= 8
            && $this->findUserByNormalizedPhone($normalizedPhone) !== null;

        if ($emailRegistered || $phoneRegistered) {
            if ($emailRegistered && $phoneRegistered) {
                $message = 'Email dan nomor HP Anda sudah terdaftar. Tidak bisa mendaftar 2 kali, silakan masuk di halaman Login.';
            } elseif ($emailRegistered) {
                $message = 'Email Anda sudah terdaftar. Tidak bisa mendaftar 2 kali, silakan masuk di halaman Login.';
            } else {
                $message = 'Nomor HP Anda sudah terdaftar. Tidak bisa mendaftar 2 kali, silakan masuk di halaman Login.';
            }

            return response()->json([
                'status' => 'error',
                'already_registered' => true,
                'email_registered' => $emailRegistered,
                'phone_registered' => $phoneRegistered,
                'message' => $message,
            ], 422);
        }

        return $this->dispatchEmailOtp(
            'xema_signup_otp:'.$email,
            $email,
            'Kode OTP Pendaftaran Xema',
            'Pendaftaran Akun'
        );
    }

    public function verifySignupOtp(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => ['required', 'email'],
            'otp' => ['required', 'string', 'regex:/^[0-9]{6}$/D'],
        ]);

        $email = strtolower(trim($validated['email']));
        $hash = Cache::get('xema_signup_otp:'.$email);

        if (! is_string($hash) || ! Hash::check($validated['otp'], $hash)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Kode OTP salah atau sudah kedaluwarsa.',
            ], 422);
        }

        Cache::forget('xema_signup_otp:'.$email);
        Cache::put('xema_signup_verified:'.$email, true, now()->addMinutes(30));

        return response()->json([
            'status' => 'success',
            'message' => 'Email berhasil diverifikasi.',
        ]);
    }

    /**
     * Menyelaraskan password akun Firebase Auth yatim (ada di Firebase, belum ada di MySQL)
     * setelah kepemilikan email terbukti lolos OTP pendaftaran.
     */
    public function syncSignupOrphanFirebase(Request $request, FirebaseAuthAdminService $firebaseAdmin): JsonResponse
    {
        $validated = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string', 'min:8'],
        ]);

        $email = strtolower(trim($validated['email']));
        if (! Cache::has('xema_signup_verified:'.$email)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Verifikasi OTP email terlebih dahulu.',
            ], 403);
        }

        if (User::whereRaw('LOWER(email) = ?', [$email])->exists()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Email sudah terdaftar. Silakan langsung Login.',
            ], 422);
        }

        if (! app()->runningUnitTests()) {
            $firebaseResult = $firebaseAdmin->updateUserPassword($email, null, $validated['password']);
            if (! $firebaseResult['ok']) {
                return response()->json([
                    'status' => 'error',
                    'message' => $firebaseResult['message'],
                ], 503);
            }
        }

        return response()->json([
            'status' => 'success',
            'message' => 'Akun Firebase siap dilanjutkan.',
        ]);
    }

    public function sendPasswordOtp(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => ['nullable', 'required_without:phone', 'email'],
            'phone' => ['nullable', 'required_without:email', 'string'],
        ]);

        if (! empty($validated['email'])) {
            $email = strtolower(trim($validated['email']));
            $user = User::whereRaw('LOWER(email) = ?', [$email])->first();
            if (! $user) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Email belum terdaftar di Xema.',
                ], 422);
            }
        } else {
            $normalizedPhone = $this->normalizePhone((string) ($validated['phone'] ?? ''));
            if (strlen($normalizedPhone) < 8) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Nomor handphone tidak valid.',
                ], 422);
            }

            $user = $this->findUserByNormalizedPhone($normalizedPhone);

            if (! $user || empty($user->email)) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Nomor handphone belum terdaftar di Xema.',
                ], 422);
            }

            $email = strtolower(trim($user->email));
        }

        $otpResponse = $this->dispatchEmailOtp(
            'xema_pw_otp:'.$email,
            $email,
            'Kode OTP Reset Password Xema',
            'Reset Password'
        );

        if ($otpResponse->getStatusCode() !== 200) {
            return $otpResponse;
        }

        $payload = $otpResponse->getData(true);
        $maskedEmail = $this->maskEmail($email);
        $payload['email'] = $email;
        $payload['masked_email'] = $maskedEmail;
        if (empty($validated['email'])) {
            $payload['message'] = "Kode OTP 6 digit telah dikirim ke Gmail terdaftar ({$maskedEmail}).";
        }

        return response()->json($payload);
    }

    private function findUserByNormalizedPhone(string $normalizedPhone, ?int $ignoreUserId = null): ?User
    {
        if ($normalizedPhone === '') {
            return null;
        }

        return User::query()
            ->when($ignoreUserId !== null, fn ($query) => $query->where('id', '!=', $ignoreUserId))
            ->whereNotNull('phone')
            ->where('phone', '!=', '')
            ->get(['id', 'email', 'phone'])
            ->first(fn (User $candidate) => $this->normalizePhone((string) $candidate->phone) === $normalizedPhone);
    }

    private function normalizePhone(string $raw): string
    {
        $digits = preg_replace('/[^0-9]/', '', $raw) ?? '';
        if (str_starts_with($digits, '62')) {
            return '0'.substr($digits, 2);
        }

        return $digits;
    }

    private function maskEmail(string $email): string
    {
        $parts = explode('@', $email, 2);
        if (count($parts) !== 2) {
            return $email;
        }

        [$local, $domain] = $parts;
        $visible = substr($local, 0, min(2, strlen($local)));

        return $visible.'***@'.$domain;
    }

    public function verifyPasswordOtp(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => ['required', 'email'],
            'otp' => ['required', 'string', 'regex:/^[0-9]{6}$/D'],
        ]);

        $email = strtolower(trim($validated['email']));
        $hash = Cache::get('xema_pw_otp:'.$email);

        if (! is_string($hash) || ! Hash::check($validated['otp'], $hash)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Kode OTP salah atau sudah kedaluwarsa.',
            ], 422);
        }

        return response()->json([
            'status' => 'success',
            'message' => 'Kode OTP terverifikasi.',
        ]);
    }

    public function resetPasswordWithOtp(Request $request, FirebaseAuthAdminService $firebaseAdmin): JsonResponse
    {
        $validated = $request->validate([
            'email' => ['required', 'email'],
            'otp' => ['required', 'string', 'regex:/^[0-9]{6}$/D'],
            'password' => ['required', 'string', 'min:6'],
        ]);

        $email = strtolower(trim($validated['email']));
        $hash = Cache::get('xema_pw_otp:'.$email);

        if (! is_string($hash) || ! Hash::check($validated['otp'], $hash)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Kode OTP salah atau sudah kedaluwarsa.',
            ], 422);
        }

        $user = User::whereRaw('LOWER(email) = ?', [$email])->firstOrFail();

        if (! app()->runningUnitTests()) {
            $firebaseResult = $firebaseAdmin->updateUserPassword($email, $user->firebase_uid, $validated['password']);
            if (! $firebaseResult['ok']) {
                return response()->json([
                    'status' => 'error',
                    'message' => $firebaseResult['message'],
                ], 503);
            }
        }

        $user->update(['password' => Hash::make($validated['password'])]);
        Cache::forget('xema_pw_otp:'.$email);

        return response()->json([
            'status' => 'success',
            'message' => 'Password berhasil diperbarui. Silakan login kembali dengan password baru.',
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->json([
            'status' => 'success',
            'message' => 'Logout berhasil.',
        ]);
    }
}
