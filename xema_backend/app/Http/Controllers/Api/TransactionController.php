<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Transaction;
use App\Models\Wallet;
use App\Services\FcmService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;

class TransactionController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $transactions = Transaction::where('user_id', $request->user()->id)
            ->latest()
            ->limit(50)
            ->get();

        return response()->json([
            'status' => 'success',
            'data' => $transactions,
        ]);
    }

    public function store(Request $request, FcmService $fcmService): JsonResponse
    {
        $validated = $request->validate([
            'type' => 'required|string|in:pulsa,kuota,pln,transfer,topup,tarik_tunai,beli_emas,jual_emas,ewallet,game',
            'title' => 'required|string|max:255',
            'target_number' => 'nullable|string|max:60',
            'provider' => 'nullable|string|max:60',
            'payment_method' => 'required|string|max:60',
            'amount' => 'required|integer|min:1',
            'admin_fee' => 'nullable|integer|min:0',
            'metadata' => 'nullable|array',
        ]);

        $user = $request->user();
        $amount = (int) $validated['amount'];
        $adminFee = (int) ($validated['admin_fee'] ?? 0);
        $totalAmount = $amount + $adminFee;
        $referenceNo = 'XM-' . strtoupper($validated['type']) . '-' . date('YmdHis') . '-' . Str::upper(Str::random(4));
        $metadata = $validated['metadata'] ?? [];
        $awaitPayment = filter_var($metadata['await_payment'] ?? false, FILTER_VALIDATE_BOOLEAN);
        $isWalletPayment = stripos($validated['payment_method'], 'Saldo Xema') !== false;

        $gatewayUrl = null;
        if ($validated['type'] === 'topup' || (! $isWalletPayment && $validated['type'] !== 'jual_emas')) {
            if ($awaitPayment) {
                $channel = strtolower((string) ($metadata['channel'] ?? ''));
                $realVa = $this->createMidtransCoreVa($referenceNo, $totalAmount, $channel, $user->email, $validated['title']);
                if ($realVa !== null) {
                    $metadata['virtual_account'] = $realVa;
                    $metadata['gateway'] = 'midtrans_core_sandbox';
                }
            }
            $gatewayUrl = $this->createMidtransSnapUrl($referenceNo, $totalAmount, $user->email, $validated['title']);
        }

        $result = DB::transaction(function () use ($user, $validated, $amount, $adminFee, $totalAmount, $referenceNo, $metadata, $awaitPayment, $isWalletPayment, $gatewayUrl) {
            $wallet = Wallet::where('user_id', $user->id)->lockForUpdate()->first();
            if (! $wallet) {
                $wallet = Wallet::create([
                    'user_id' => $user->id,
                    'balance' => 1500000,
                    'xema_points' => 2500,
                    'gold_grams' => 0,
                ]);
            }

            $status = ($awaitPayment && ! $isWalletPayment) ? 'pending' : 'success';

            if ($validated['type'] === 'topup') {
                $wallet->balance += $amount;
            } elseif ($validated['type'] === 'jual_emas') {
                $wallet->balance += $amount;
            } elseif ($isWalletPayment) {
                if ($wallet->balance < $totalAmount) {
                    return ['error' => 'Saldo Xema Wallet tidak mencukupi.'];
                }
                $wallet->balance -= $totalAmount;
                $wallet->xema_points += 100;
            } elseif ($status === 'success') {
                $wallet->xema_points += 100;
            }

            $wallet->save();

            $transaction = Transaction::create([
                'user_id' => $user->id,
                'reference_no' => $referenceNo,
                'type' => $validated['type'],
                'title' => $validated['title'],
                'target_number' => $validated['target_number'] ?? null,
                'provider' => $validated['provider'] ?? null,
                'payment_method' => $validated['payment_method'],
                'amount' => $amount,
                'admin_fee' => $adminFee,
                'total_amount' => $totalAmount,
                'status' => $status,
                'payment_gateway_url' => $gatewayUrl,
                'metadata' => empty($metadata) ? null : $metadata,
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
            ], 422);
        }

        if ($result['transaction']->status === 'success') {
            $formattedAmount = number_format($totalAmount, 0, ',', '.');
            $fcmService->sendToUser(
                $user,
                'Transaksi Xema Berhasil',
                "{$validated['title']} senilai Rp {$formattedAmount} berhasil diproses.",
                'transaction'
            );
        }

        return response()->json([
            'status' => 'success',
            'message' => $result['transaction']->status === 'pending'
                ? 'Menunggu pembayaran.'
                : 'Transaksi berhasil dicatat.',
            'transaction' => $result['transaction'],
            'wallet' => $result['wallet'],
        ], 201);
    }

    public function showStatus(Request $request, Transaction $transaction, FcmService $fcmService): JsonResponse
    {
        if ($transaction->user_id !== $request->user()->id) {
            return response()->json(['status' => 'error', 'message' => 'Akses ditolak.'], 403);
        }

        if ($transaction->status === 'pending') {
            $remoteStatus = $this->checkMidtransTransactionStatus($transaction->reference_no);
            if (in_array($remoteStatus, ['settlement', 'capture'], true)) {
                $transaction = self::settlePending($transaction, $fcmService);
            } elseif (in_array($remoteStatus, ['expire', 'cancel', 'deny'], true)) {
                $transaction->update(['status' => 'failed']);
            }
        }

        return response()->json([
            'status' => 'success',
            'transaction' => $transaction->fresh(),
        ]);
    }

    public static function settlePending(Transaction $transaction, FcmService $fcmService): Transaction
    {
        $settledNow = false;
        DB::transaction(function () use ($transaction, &$settledNow) {
            $locked = Transaction::where('id', $transaction->id)->lockForUpdate()->first();
            if (! $locked || $locked->status !== 'pending') {
                return;
            }
            $locked->update(['status' => 'success']);
            $wallet = Wallet::where('user_id', $locked->user_id)->lockForUpdate()->first();
            if ($wallet) {
                $wallet->xema_points += 100;
                $wallet->save();
            }
            $settledNow = true;
        });

        $fresh = $transaction->fresh();
        if ($settledNow && $fresh && $fresh->user) {
            $formattedAmount = number_format($fresh->total_amount, 0, ',', '.');
            $fcmService->sendToUser(
                $fresh->user,
                'Transaksi Xema Berhasil',
                "{$fresh->title} senilai Rp {$formattedAmount} berhasil dibayar.",
                'transaction'
            );
        }

        return $fresh ?? $transaction;
    }

    private function createMidtransCoreVa(string $orderId, int $grossAmount, string $channel, string $email, string $itemName): ?string
    {
        $serverKey = env('MIDTRANS_SERVER_KEY');
        if (empty($serverKey)) {
            return null;
        }

        $supportedVaBanks = ['bca', 'bni', 'bri', 'cimb'];
        if (! in_array($channel, $supportedVaBanks, true) && $channel !== 'permata') {
            return null;
        }

        try {
            $payload = [
                'transaction_details' => [
                    'order_id' => $orderId,
                    'gross_amount' => $grossAmount,
                ],
                'customer_details' => ['email' => $email],
                'item_details' => [[
                    'id' => $orderId,
                    'price' => $grossAmount,
                    'quantity' => 1,
                    'name' => Str::limit($itemName, 45),
                ]],
            ];

            if ($channel === 'permata') {
                $payload['payment_type'] = 'permata';
            } else {
                $payload['payment_type'] = 'bank_transfer';
                $payload['bank_transfer'] = ['bank' => $channel];
            }

            $response = Http::withBasicAuth($serverKey, '')
                ->timeout(4)
                ->post('https://api.sandbox.midtrans.com/v2/charge', $payload);

            if ($response->successful()) {
                $va = $response->json('va_numbers.0.va_number') ?? $response->json('permata_va_number');
                if (is_string($va) && $va !== '') {
                    return trim(chunk_split($va, 4, ' '));
                }
            }
        } catch (\Throwable) {
            // Jatuh ke nomor VA deterministik lokal jika sandbox tidak terjangkau
        }

        return null;
    }

    private function checkMidtransTransactionStatus(string $orderId): ?string
    {
        $serverKey = env('MIDTRANS_SERVER_KEY');
        if (empty($serverKey)) {
            return null;
        }

        try {
            $response = Http::withBasicAuth($serverKey, '')
                ->timeout(4)
                ->get("https://api.sandbox.midtrans.com/v2/{$orderId}/status");

            if ($response->successful()) {
                $txStatus = $response->json('transaction_status');
                return is_string($txStatus) ? strtolower($txStatus) : null;
            }
        } catch (\Throwable) {
            return null;
        }

        return null;
    }

    private function createMidtransSnapUrl(string $orderId, int $grossAmount, string $email, string $itemName): string
    {
        $serverKey = env('MIDTRANS_SERVER_KEY');
        if (! empty($serverKey)) {
            try {
                $response = Http::withBasicAuth($serverKey, '')
                    ->timeout(5)
                    ->post('https://app.sandbox.midtrans.com/snap/v1/transactions', [
                        'transaction_details' => [
                            'order_id' => $orderId,
                            'gross_amount' => $grossAmount,
                        ],
                        'customer_details' => [
                            'email' => $email,
                        ],
                        'item_details' => [
                            [
                                'id' => $orderId,
                                'price' => $grossAmount,
                                'quantity' => 1,
                                'name' => Str::limit($itemName, 45),
                            ],
                        ],
                    ]);

                if ($response->successful() && $response->json('redirect_url')) {
                    return $response->json('redirect_url');
                }
            } catch (\Throwable) {
                // Jatuh ke URL simulasi sandbox jika offline / key sandbox belum valid
            }
        }

        return "https://app.sandbox.midtrans.com/snap/v2/vtweb/{$orderId}";
    }
}
