<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Transaction;
use App\Models\Wallet;
use App\Services\FcmService;
use App\Services\TransactionPin;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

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

    public function store(Request $request, FcmService $fcmService, TransactionPin $transactionPin): JsonResponse
    {
        if ($request->input('type') === 'transfer') {
            return $this->storeBankTransfer($request, $fcmService, $transactionPin);
        }

        $validated = $request->validate([
            'type' => 'required|string|in:pulsa,kuota,pln,transfer,topup,tarik_tunai,beli_emas,jual_emas,ewallet,game',
            'title' => 'required|string|max:255',
            'target_number' => 'nullable|string|max:60',
            'provider' => 'nullable|string|max:60',
            'payment_method' => 'required|string|max:60',
            'amount' => 'required|integer|min:1000',
            'admin_fee' => 'nullable|integer|min:0',
            'metadata' => 'nullable|array',
        ]);

        abort_if(
            $validated['type'] === 'topup' && in_array($validated['payment_method'], config('transfer.demo_topup_methods'), true),
            422,
            'Virtual Account ini hanya contoh. Saldo tidak berubah.'
        );

        if ($validated['type'] === 'topup' && $validated['payment_method'] === 'Midtrans Sandbox Gateway') {
            return $this->startMidtransTopup($request, (int) $validated['amount']);
        }

        $user = $request->user();
        $amount = (int) $validated['amount'];
        $adminFee = (int) ($validated['admin_fee'] ?? 0);
        $totalAmount = $amount + $adminFee;
        $referenceNo = 'XM-'.strtoupper($validated['type']).'-'.date('YmdHis').'-'.Str::upper(Str::random(4));

        $result = DB::transaction(function () use ($user, $validated, $amount, $adminFee, $totalAmount, $referenceNo) {
            $wallet = Wallet::where('user_id', $user->id)->lockForUpdate()->first();
            if (! $wallet) {
                $wallet = Wallet::create([
                    'user_id' => $user->id,
                    'balance' => 1500000,
                    'xema_points' => 2500,
                    'gold_grams' => 0,
                ]);
            }

            $isWalletPayment = stripos($validated['payment_method'], 'Saldo Xema') !== false;
            $gatewayUrl = null;
            $status = 'success';

            if ($validated['type'] === 'topup') {
                $wallet->balance += $amount;
                $gatewayUrl = $this->createMidtransSnapUrl($referenceNo, $totalAmount, $user->email, $validated['title']);
            } elseif ($validated['type'] === 'jual_emas') {
                $wallet->balance += $amount;
            } elseif ($isWalletPayment) {
                if ($wallet->balance < $totalAmount) {
                    return ['error' => 'Saldo Xema Wallet tidak mencukupi.'];
                }
                $wallet->balance -= $totalAmount;
                $wallet->xema_points += 100;
            } else {
                // Pembayaran melalui transfer bank / e-wallet / Midtrans gateway
                $gatewayUrl = $this->createMidtransSnapUrl($referenceNo, $totalAmount, $user->email, $validated['title']);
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
                'metadata' => $validated['metadata'] ?? null,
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

        $formattedAmount = number_format($totalAmount, 0, ',', '.');
        $fcmService->sendToUser(
            $user,
            'Transaksi Xema Berhasil',
            "{$validated['title']} senilai Rp {$formattedAmount} berhasil diproses.",
            'transaction'
        );

        return response()->json([
            'status' => 'success',
            'message' => 'Transaksi berhasil dicatat.',
            'transaction' => $result['transaction'],
            'wallet' => $result['wallet'],
        ], 201);
    }

    public function transferRules(): JsonResponse
    {
        return response()->json([
            'admin_fee' => config('transfer.admin_fee'),
            'minimum_amount' => config('transfer.minimum_amount'),
            'banks' => config('transfer.banks'),
        ]);
    }

    private function storeBankTransfer(Request $request, FcmService $fcmService, TransactionPin $transactionPin): JsonResponse
    {
        $banks = config('transfer.banks');
        $provider = $request->input('provider');
        $bank = is_string($provider) ? ($banks[$provider] ?? null) : null;
        [$minDigits, $maxDigits, $minAmount] = array_pad($bank ?? [8, 16], 3, config('transfer.minimum_amount'));
        $validated = $request->validate([
            'provider' => ['required', 'string', Rule::in(array_keys($banks))],
            'target_number' => ['required', 'string', "regex:/^[0-9]{{$minDigits},{$maxDigits}}$/D"],
            'amount' => ['required', 'integer', 'min:'.$minAmount],
            'quoted_admin_fee' => ['required', 'integer', 'min:0'],
            'request_id' => ['required', 'uuid'],
            'pin' => ['required', 'string', 'regex:/^[0-9]{6}$/D'],
        ], [
            'target_number.regex' => "Nomor rekening harus terdiri dari {$minDigits} sampai {$maxDigits} digit.",
            'amount.min' => 'Minimum transfer Rp '.number_format($minAmount, 0, ',', '.').'.',
        ]);

        $user = $request->user();
        $transactionPin->verify($user, $validated['pin']);
        $amount = (int) $validated['amount'];
        $adminFee = (int) config('transfer.admin_fee');
        $reference = 'XM-TR-'.substr(hash('sha256', $user->id.':'.strtolower($validated['request_id'])), 0, 32);

        [$transaction, $wallet, $created] = DB::transaction(function () use ($user, $validated, $amount, $adminFee, $reference) {
            $wallet = Wallet::where('user_id', $user->id)->lockForUpdate()->first();
            if (! $wallet) {
                throw ValidationException::withMessages(['wallet' => 'Saldo Xema belum tersedia.']);
            }

            $existing = Transaction::where('user_id', $user->id)->where('reference_no', $reference)->first();
            if ($existing) {
                if ($existing->provider !== $validated['provider'] || $existing->target_number !== $validated['target_number'] || $existing->amount !== $amount) {
                    abort(409, 'Nominal atau tujuan berbeda dari permintaan transfer sebelumnya.');
                }

                return [$existing, $wallet, false];
            }

            abort_if((int) $validated['quoted_admin_fee'] !== $adminFee, 409, 'Biaya admin berubah. Buka kembali menu Transfer untuk memperbarui rincian.');

            if ($wallet->balance - $adminFee < $amount) {
                throw ValidationException::withMessages(['amount' => 'Saldo Xema tidak mencukupi untuk nominal dan biaya admin.']);
            }

            $totalAmount = $amount + $adminFee;
            $wallet->balance -= $totalAmount;
            $wallet->xema_points += 100;
            $wallet->save();

            $transaction = Transaction::create([
                'user_id' => $user->id,
                'reference_no' => $reference,
                'type' => 'transfer',
                'title' => 'Transfer demo ke '.$validated['provider'],
                'target_number' => $validated['target_number'],
                'provider' => $validated['provider'],
                'payment_method' => 'Saldo Xema Wallet',
                'amount' => $amount,
                'admin_fee' => $adminFee,
                'total_amount' => $totalAmount,
                'status' => 'success',
                'metadata' => ['simulation' => true],
            ]);

            return [$transaction, $wallet, true];
        }, 3);

        if ($created) {
            $fcmService->sendToUser($user, 'Transfer demo tercatat', $transaction->title, 'transaction');
        }

        return response()->json([
            'status' => 'success',
            'transaction' => $transaction,
            'wallet' => $wallet,
        ], $created ? 201 : 200);
    }

    private function startMidtransTopup(Request $request, int $amount): JsonResponse
    {
        $user = $request->user();
        $reference = 'XM-TOPUP-'.Str::upper(Str::random(24));
        $url = $this->createMidtransSnapUrl($reference, $amount, $user->email, 'Isi Saldo Xema', strict: true);
        $transaction = Transaction::create([
            'user_id' => $user->id,
            'reference_no' => $reference,
            'type' => 'topup',
            'title' => 'Isi Saldo Midtrans',
            'payment_method' => 'Midtrans Sandbox Gateway',
            'amount' => $amount,
            'admin_fee' => 0,
            'total_amount' => $amount,
            'status' => 'pending',
            'payment_gateway_url' => $url,
        ]);

        return response()->json(['status' => 'success', 'transaction' => $transaction], 201);
    }

    public function checkMidtransTopup(Request $request, FcmService $fcmService): JsonResponse
    {
        $data = $request->validate(['reference' => 'nullable|string|max:40']);
        $user = $request->user();
        $query = Transaction::where('user_id', $user->id)
            ->where('type', 'topup')->where('payment_method', 'Midtrans Sandbox Gateway');
        $transaction = isset($data['reference'])
            ? $query->where('reference_no', $data['reference'])->firstOrFail()
            : $query->where('status', 'pending')->latest('id')->first();
        if (! $transaction) {
            return response()->json(['status' => 'none']);
        }

        $credited = false;
        if ($transaction->status === 'pending') {
            $key = env('MIDTRANS_SERVER_KEY');
            abort_if(empty($key), 503, 'Midtrans Sandbox belum dikonfigurasi.');
            try {
                $result = Http::withBasicAuth($key, '')->acceptJson()->timeout(7)->get(
                    'https://api.sandbox.midtrans.com/v2/'.rawurlencode($transaction->reference_no).'/status'
                );
            } catch (ConnectionException) {
                abort(503, 'Status pembayaran belum bisa diperiksa. Coba lagi dari Isi Saldo.');
            }
            $remote = $result->json();
            $notStarted = (string) ($remote['status_code'] ?? '') === '404';
            abort_unless($result->successful() || $notStarted, 503, 'Status pembayaran belum bisa diperiksa di Midtrans.');
            $status = $remote['transaction_status'] ?? null;
            $fraud = $remote['fraud_status'] ?? 'accept';
            if (! $notStarted && $status !== null) {
                abort_unless(
                    ($remote['order_id'] ?? null) === $transaction->reference_no
                    && preg_match('/^[0-9]+(?:\.00)?$/D', (string) ($remote['gross_amount'] ?? ''))
                    && (int) $remote['gross_amount'] === $transaction->total_amount
                    && ($remote['currency'] ?? 'IDR') === 'IDR',
                    502,
                    'Rincian pembayaran tidak cocok.'
                );
                $paid = in_array($status, ['settlement', 'capture'], true)
                    && (string) ($remote['status_code'] ?? '') === '200' && $fraud === 'accept';
                $failed = in_array($status, ['expire', 'cancel', 'deny', 'failure'], true);
                if ($paid || $failed) {
                    [$transaction, $credited] = DB::transaction(function () use ($user, $transaction, $paid) {
                        $wallet = Wallet::where('user_id', $user->id)->lockForUpdate()->firstOrFail();
                        $current = Transaction::whereKey($transaction->id)->lockForUpdate()->firstOrFail();
                        if ($current->status !== 'pending') {
                            return [$current, false];
                        }
                        if ($paid) {
                            $wallet->increment('balance', $current->amount);
                        }
                        $current->update(['status' => $paid ? 'success' : 'failed']);

                        return [$current, $paid];
                    }, 3);
                }
            }
        }

        if ($credited) {
            $fcmService->sendToUser($user, 'Isi saldo berhasil', 'Pembayaran Midtrans terverifikasi.', 'transaction');
        }

        return response()->json([
            'status' => $transaction->status,
            'transaction' => $transaction,
            'wallet' => Wallet::where('user_id', $user->id)->first(),
        ]);
    }

    private function createMidtransSnapUrl(string $orderId, int $grossAmount, string $email, string $itemName, bool $strict = false): string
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

        abort_if($strict, 502, 'Checkout Midtrans Sandbox belum bisa dibuat.');

        return "https://app.sandbox.midtrans.com/snap/v2/vtweb/{$orderId}";
    }
}
