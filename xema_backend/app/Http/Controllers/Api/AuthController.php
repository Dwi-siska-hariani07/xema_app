<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Models\Wallet;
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
        ]);

        $email = strtolower(trim($validated['email']));
        if (User::whereRaw('LOWER(email) = ?', [$email])->exists()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Email sudah terdaftar. Silakan masuk (Login).',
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

            $user = User::whereNotNull('phone')
                ->where('phone', '!=', '')
                ->get(['id', 'email', 'phone'])
                ->first(fn (User $candidate) => $this->normalizePhone((string) $candidate->phone) === $normalizedPhone);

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
        $payload['email'] = $email;
        if (empty($validated['email'])) {
            $maskedEmail = $this->maskEmail($email);
            $payload['message'] = "Kode OTP 6 digit telah dikirim ke Gmail terdaftar ({$maskedEmail}).";
        }

        return response()->json($payload);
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

    public function verifyFace(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => ['nullable', 'email'],
            'otp' => ['nullable', 'string', 'regex:/^[0-9]{6}$/D'],
            'method' => ['required', 'string', 'in:blink,demo'],
        ]);

        $authUser = $request->user('sanctum') ?? auth('sanctum')->user();
        $user = null;

        if ($authUser instanceof User) {
            $user = $authUser;
        } else {
            if (empty($validated['email']) || empty($validated['otp'])) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Sesi OTP reset password diperlukan untuk mencatat verifikasi wajah.',
                ], 422);
            }

            $email = strtolower(trim($validated['email']));
            $hash = Cache::get('xema_pw_otp:'.$email);

            if (! is_string($hash) || ! Hash::check($validated['otp'], $hash)) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Kode OTP sudah kedaluwarsa atau tidak valid. Ulangi verifikasi OTP.',
                ], 422);
            }

            $user = User::whereRaw('LOWER(email) = ?', [$email])->first();
            if (! $user) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Akun pengguna tidak ditemukan.',
                ], 404);
            }

            Cache::put('xema_pw_face_verified:'.$email, $validated['method'], now()->addMinutes(15));
        }

        $verifiedAt = now();
        $user->update(['face_verified_at' => $verifiedAt]);

        return response()->json([
            'status' => 'success',
            'message' => 'Verifikasi wajah berhasil dicatat.',
            'face_verified_at' => $verifiedAt->toIso8601String(),
        ]);
    }

    public function resetPasswordWithOtp(Request $request): JsonResponse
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
        $user->update(['password' => Hash::make($validated['password'])]);
        Cache::forget('xema_pw_otp:'.$email);
        Cache::forget('xema_pw_face_verified:'.$email);

        return response()->json([
            'status' => 'success',
            'message' => 'Password berhasil diperbarui.',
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
