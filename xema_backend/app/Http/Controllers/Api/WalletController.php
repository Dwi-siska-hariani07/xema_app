<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\EwalletAccount;
use App\Models\PushNotification;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use App\Services\FcmService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class WalletController extends Controller
{
    private const REDEEM_OPTIONS = [
        100000 => 10000,
        200000 => 20000,
        500000 => 50000,
        1000000 => 100000,
    ];
    public function show(Request $request): JsonResponse
    {
        $user = $request->user();
        $wallet = Wallet::firstOrCreate(
            ['user_id' => $user->id],
            [
                'balance' => 1500000,
                'xema_points' => 2500,
                'gold_grams' => 0,
            ]
        );

        return response()->json([
            'status' => 'success',
            'wallet' => $wallet,
        ]);
    }

    public function redeemPoints(Request $request, FcmService $fcmService): JsonResponse
    {
        $validated = $request->validate([
            'points_cost' => ['required', 'integer', Rule::in(array_keys(self::REDEEM_OPTIONS))],
        ]);

        $pointsCost = (int) $validated['points_cost'];
        $cashReward = self::REDEEM_OPTIONS[$pointsCost];
        $user = $request->user();
        $referenceNo = 'XM-POIN-'.date('YmdHis').'-'.Str::upper(Str::random(4));
        $formattedPts = number_format($pointsCost, 0, ',', '.');

        $result = DB::transaction(function () use ($user, $pointsCost, $cashReward, $referenceNo, $formattedPts) {
            $wallet = Wallet::where('user_id', $user->id)->lockForUpdate()->first();
            if (! $wallet) {
                $wallet = Wallet::create([
                    'user_id' => $user->id,
                    'balance' => 1500000,
                    'xema_points' => 2500,
                    'gold_grams' => 0,
                ]);
            }

            if ($wallet->xema_points < $pointsCost) {
                return [
                    'error' => "Poin kamu belum mencukupi ({$wallet->xema_points} POIN, butuh {$formattedPts} POIN).",
                    'wallet' => $wallet,
                ];
            }

            $wallet->xema_points -= $pointsCost;
            $wallet->balance += $cashReward;
            $wallet->save();

            $transaction = Transaction::create([
                'user_id' => $user->id,
                'reference_no' => $referenceNo,
                'type' => 'redeem_points',
                'title' => "Tukar {$formattedPts} Xema Poin",
                'target_number' => 'Xema Reward',
                'provider' => 'Xema Poin',
                'payment_method' => 'Xema Poin',
                'amount' => $cashReward,
                'admin_fee' => 0,
                'total_amount' => $cashReward,
                'status' => 'success',
                'metadata' => [
                    'points_cost' => $pointsCost,
                    'cash_reward' => $cashReward,
                ],
            ]);

            return [
                'transaction' => $transaction,
                'wallet' => $wallet,
            ];
        });

        if (isset($result['error'])) {
            return response()->json([
                'status' => 'error',
                'message' => $result['error'],
                'wallet' => $result['wallet'],
            ], 422);
        }

        $formattedCash = number_format($cashReward, 0, ',', '.');
        $fcmService->sendToUser(
            $user,
            'Penukaran Xema Poin Berhasil',
            "Penukaran {$formattedPts} Xema Poin berhasil! Saldo Rp {$formattedCash} telah ditambahkan ke Xema Wallet.",
            'transaction'
        );

        return response()->json([
            'status' => 'success',
            'message' => "Penukaran {$formattedPts} POIN berhasil!",
            'transaction' => $result['transaction'],
            'wallet' => $result['wallet'],
        ], 201);
    }

    public function lookup(Request $request): JsonResponse
    {
        $rawPhone = (string) $request->query('phone', '');
        $merchant = trim((string) $request->query('merchant', 'DANA'));
        $digits = EwalletAccount::normalizePhone($rawPhone);

        if (strlen($digits) < 4) {
            return response()->json([
                'status' => 'success',
                'found' => false,
                'valid_prefix' => false,
                'name' => null,
                'message' => "Nomor {$merchant} minimal 10 digit.",
            ]);
        }

        $spec = EwalletAccount::operatorSpecForPhone($digits);
        if ($spec === null) {
            return response()->json([
                'status' => 'success',
                'found' => false,
                'valid_prefix' => false,
                'name' => null,
                'message' => 'Nomor ini tidak ditemukan',
            ]);
        }

        if (strlen($digits) < $spec['min']) {
            return response()->json([
                'status' => 'success',
                'found' => false,
                'valid_prefix' => true,
                'name' => null,
                'message' => "Nomor {$merchant} minimal {$spec['min']} digit.",
            ]);
        }

        if (strlen($digits) > $spec['max']) {
            return response()->json([
                'status' => 'success',
                'found' => false,
                'valid_prefix' => true,
                'name' => null,
                'message' => 'Nomor ini tidak ditemukan',
            ]);
        }

        $intlDigits = str_starts_with($digits, '0')
            ? '62' . substr($digits, 1)
            : $digits;

        $matchedUser = User::with('wallet')
            ->whereNotNull('phone')
            ->get(['id', 'name', 'phone'])
            ->first(function (User $u) use ($digits, $intlDigits) {
                $userDigits = EwalletAccount::normalizePhone((string) $u->phone);
                return $userDigits === $digits || $userDigits === $intlDigits;
            });

        if (strcasecmp($merchant, 'Xema') === 0) {
            $hasWallet = $matchedUser !== null && $matchedUser->wallet !== null;

            return response()->json([
                'status' => 'success',
                'found' => $hasWallet,
                'valid_prefix' => true,
                'name' => $hasWallet ? $matchedUser->name : null,
                'message' => $hasWallet
                    ? 'Akun Xema ditemukan.'
                    : 'Nomor ini tidak ditemukan',
            ]);
        }

        // Untuk DANA / GoPay / ShopeePay: cek direktori admin & tabel users dulu agar mendapat nama asli jika ada;
        // jika belum ada di database tetapi nomor sesuai standar panjang provider, tetap diterima.
        if (Schema::hasTable('ewallet_accounts')) {
            EwalletAccount::seedDefaultsIfEmpty();

            $sandboxAccount = EwalletAccount::where('merchant', $merchant)
                ->where('phone', $digits)
                ->where('is_active', true)
                ->first();

            if ($sandboxAccount !== null) {
                return response()->json([
                    'status' => 'success',
                    'found' => true,
                    'valid_prefix' => true,
                    'name' => $sandboxAccount->account_name,
                    'message' => "Akun {$merchant} ditemukan.",
                ]);
            }
        }

        $resolvedName = $matchedUser?->name ?? EwalletAccount::fallbackNameForPhone($digits);

        return response()->json([
            'status' => 'success',
            'found' => true,
            'valid_prefix' => true,
            'name' => $resolvedName,
            'message' => "Akun {$merchant} ({$spec['operator']}) valid.",
        ]);
    }

    public function notifications(Request $request): JsonResponse
    {
        $userId = $request->user()->id;

        $notifications = PushNotification::where(function ($query) use ($userId) {
            $query->where('user_id', $userId)->orWhereNull('user_id');
        })
            ->latest()
            ->limit(50)
            ->get();

        return response()->json([
            'status' => 'success',
            'data' => $notifications,
        ]);
    }

    public function sendTestNotification(Request $request, FcmService $fcmService): JsonResponse
    {
        $validated = $request->validate([
            'title' => 'nullable|string|max:120',
            'body' => 'nullable|string|max:255',
        ]);

        $notif = $fcmService->sendToUser(
            $request->user(),
            $validated['title'] ?? 'Tes Notifikasi Xema',
            $validated['body'] ?? 'Push notification dari Laravel ke Firebase berhasil!',
            'system'
        );

        return response()->json([
            'status' => 'success',
            'notification' => $notif,
        ]);
    }
}
