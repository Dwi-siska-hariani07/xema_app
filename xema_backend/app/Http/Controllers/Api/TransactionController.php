<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use App\Services\FcmService;
use App\Services\MidtransGatewayService;
use App\Services\TransactionEmailService;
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
    public function index(Request $request, FcmService $fcmService): JsonResponse
    {
        $syncedGatewayCount = 0;
        $transactions = Transaction::where('user_id', $request->user()->id)
            ->latest()
            ->limit(50)
            ->get()
            ->map(function (Transaction $tx) use ($fcmService, &$syncedGatewayCount) {
                if ($tx->status === 'pending' && $tx->type === 'tarik_tunai') {
                    return self::expireCashWithdrawalIfNeeded($tx, $fcmService);
                }

                if ($tx->status === 'pending'
                    && ! empty($tx->payment_gateway_url)
                    && $syncedGatewayCount < 3
                    && ($tx->created_at === null || $tx->created_at->gt(now()->subDay()))) {
                    $syncedGatewayCount++;
                    self::syncPendingFromMidtrans($tx, $fcmService);

                    return $tx->fresh() ?? $tx;
                }

                return $tx;
            });

        return response()->json([
            'status' => 'success',
            'data' => $transactions,
        ]);
    }

    public function store(Request $request, FcmService $fcmService, TransactionPin $transactionPin, TransactionEmailService $emailService): JsonResponse
    {
        if ($request->input('type') === 'transfer') {
            return $this->storeBankTransfer($request, $fcmService, $transactionPin, $emailService);
        }

        if ($request->input('type') === 'tarik_tunai') {
            return $this->storeCashWithdrawal($request, $fcmService, $transactionPin, $emailService);
        }

        $validated = $request->validate([
            'type' => 'required|string|in:pulsa,kuota,pln,transfer,topup,tarik_tunai,ewallet,game',
            'title' => 'required|string|max:255',
            'target_number' => 'nullable|string|max:60',
            'provider' => 'nullable|string|max:60',
            'payment_method' => 'required|string|max:60',
            'amount' => 'required|integer|min:1',
            'admin_fee' => 'nullable|integer|min:0',
            'metadata' => 'nullable|array',
        ]);

        if ($validated['type'] === 'topup' && (int) $validated['amount'] < 1000) {
            throw ValidationException::withMessages([
                'amount' => 'Minimal isi saldo adalah Rp 1.000.',
            ]);
        }

        abort_if(
            $validated['type'] === 'topup' && in_array($validated['payment_method'], config('transfer.demo_topup_methods'), true),
            422,
            'Virtual Account ini hanya contoh. Saldo tidak berubah.'
        );

        abort_if(
            strcasecmp($validated['payment_method'], 'Xema Poin') === 0,
            422,
            'Gunakan endpoint penukaran Xema Poin.'
        );

        if ($validated['type'] === 'topup' && $validated['payment_method'] === 'Midtrans Sandbox Gateway') {
            return $this->startMidtransTopup($request, (int) $validated['amount']);
        }

        $user = $request->user();
        $amount = (int) $validated['amount'];
        $adminFee = (int) ($validated['admin_fee'] ?? 0);
        $metadata = $validated['metadata'] ?? [];
        $discountPercent = 0;
        $discountAmount = 0;
        if ($validated['type'] === 'pulsa') {
            $pulsaCount = Transaction::where('user_id', $user->id)
                ->where('type', 'pulsa')
                ->where('status', 'success')
                ->count();
            $discountPercent = self::calculatePulsaPromoPercent($pulsaCount);
            $discountAmount = (int) floor($amount * $discountPercent / 100);
            if ($discountPercent > 0) {
                $metadata['promo_discount_percent'] = $discountPercent;
                $metadata['promo_discount_amount'] = $discountAmount;
            }
        }
        $payableBase = max(1, $amount - $discountAmount);
        $totalAmount = $payableBase + $adminFee;
        $referenceNo = 'XM-'.strtoupper($validated['type']).'-'.date('YmdHis').'-'.Str::upper(Str::random(4));
        $awaitPayment = filter_var($metadata['await_payment'] ?? false, FILTER_VALIDATE_BOOLEAN);
        $isWalletPayment = stripos($validated['payment_method'], 'Saldo Xema') !== false;
        $paymentFlow = strtolower((string) ($metadata['payment_flow'] ?? ''));
        $useSnapOnly = in_array($paymentFlow, ['midtrans_snap', 'midtrans_payment_link'], true);

        $gatewayUrl = null;
        if ($validated['type'] === 'topup' || ! $isWalletPayment) {
            $channel = strtolower(trim((string) ($metadata['channel'] ?? '')));
            if ($awaitPayment && ! $useSnapOnly) {
                $realVa = $this->createMidtransCoreVa($referenceNo, $totalAmount, $channel, $user->email, $validated['title']);
                if ($realVa !== null) {
                    $metadata['virtual_account'] = $realVa;
                    $metadata['gateway'] = 'midtrans_core_sandbox';
                }
            }
            $gatewaySession = app(MidtransGatewayService::class)->createCheckoutLink(
                $referenceNo,
                $totalAmount,
                $user->email,
                $validated['title'],
                phone: $user->phone,
                strict: $useSnapOnly,
                channel: $channel !== '' ? $channel : null,
                customerName: $user->name
            );
            $gatewayUrl = $gatewaySession['url'];
            if ($useSnapOnly || $gatewaySession['mode'] === 'midtrans_payment_link') {
                $metadata['gateway'] = $gatewaySession['mode'];
            }
        }

        $isPeerXemaTransfer = $validated['type'] === 'ewallet'
            && strcasecmp(trim((string) ($validated['provider'] ?? '')), 'Xema') === 0
            && $isWalletPayment
            && ! $awaitPayment;

        $result = DB::transaction(function () use ($user, $validated, $amount, $adminFee, $totalAmount, $referenceNo, $metadata, $awaitPayment, $isWalletPayment, $gatewayUrl, $isPeerXemaTransfer) {
            $recipientUser = null;
            if ($isPeerXemaTransfer) {
                $recipientUser = User::findByNormalizedPhone((string) ($validated['target_number'] ?? ''));
                if (! $recipientUser) {
                    return ['error' => 'Nomor Xema tujuan belum terdaftar.'];
                }
                if ($recipientUser->id === $user->id) {
                    return ['error' => 'Tidak bisa mengirim saldo ke nomor Xema sendiri.'];
                }
            }

            // Kunci wallet secara terurut berdasarkan user_id agar transfer antar-teman aman dari deadlock.
            if ($recipientUser !== null && $recipientUser->id < $user->id) {
                Wallet::where('user_id', $recipientUser->id)->lockForUpdate()->first();
            }

            $wallet = Wallet::where('user_id', $user->id)->lockForUpdate()->first();
            if (! $wallet) {
                $wallet = Wallet::create([
                    'user_id' => $user->id,
                    'balance' => 0,
                    'xema_points' => 0,
                    'gold_grams' => 0,
                ]);
            }

            $recipientWallet = null;
            if ($recipientUser !== null) {
                $recipientWallet = Wallet::where('user_id', $recipientUser->id)->lockForUpdate()->first();
                if (! $recipientWallet) {
                    $recipientWallet = Wallet::create([
                        'user_id' => $recipientUser->id,
                        'balance' => 0,
                        'xema_points' => 0,
                        'gold_grams' => 0,
                    ]);
                }
            }

            $status = ($awaitPayment && ! $isWalletPayment) ? 'pending' : 'success';

            if ($validated['type'] === 'topup') {
                $wallet->balance += $amount;
            } elseif ($isWalletPayment) {
                if ($wallet->balance < $totalAmount) {
                    return ['error' => 'Saldo Xema Wallet tidak mencukupi.'];
                }
                $wallet->balance -= $totalAmount;
                $wallet->xema_points += self::calculateXemaPoints($validated['type'], $amount);
            } elseif ($status === 'success') {
                $wallet->xema_points += self::calculateXemaPoints($validated['type'], $amount);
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

            if ($recipientUser !== null && $recipientWallet !== null && $status === 'success') {
                $recipientWallet->balance += $amount;
                $recipientWallet->save();

                $senderLabel = trim((string) ($user->name ?: $user->phone ?: 'Pengguna Xema'));
                Transaction::create([
                    'user_id' => $recipientUser->id,
                    'reference_no' => $referenceNo.'-IN',
                    'type' => 'topup',
                    'title' => "Terima Saldo Xema dari {$senderLabel}",
                    'target_number' => $user->phone,
                    'provider' => 'Xema',
                    'payment_method' => 'Transfer Sesama Xema',
                    'amount' => $amount,
                    'admin_fee' => 0,
                    'total_amount' => $amount,
                    'status' => 'success',
                    'metadata' => [
                        'sender_user_id' => $user->id,
                        'sender_name' => $user->name,
                        'sender_phone' => $user->phone,
                    ],
                ]);
            }

            return [
                'transaction' => $transaction,
                'wallet' => $wallet,
                'recipient' => $recipientUser,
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
            $earnedPoints = self::calculateXemaPoints($validated['type'], $amount);
            $pointsSuffix = $earnedPoints > 0
                ? ' Selamat, kamu mendapat +'.number_format($earnedPoints, 0, ',', '.').' Xema Poin!'
                : '';
            $fcmService->sendToUser(
                $user,
                'Transaksi Xema Berhasil',
                "{$validated['title']} senilai Rp {$formattedAmount} berhasil diproses.{$pointsSuffix}",
                'transaction'
            );
            $emailService->sendIfOutgoing($user, $result['transaction']);

            $recipientUser = $result['recipient'] ?? null;
            if ($recipientUser instanceof User) {
                $receivedFormatted = number_format($amount, 0, ',', '.');
                $senderLabel = trim((string) ($user->name ?: $user->phone ?: 'Pengguna Xema'));
                $fcmService->sendToUser(
                    $recipientUser,
                    'Saldo Xema Masuk',
                    "Kamu menerima Rp {$receivedFormatted} dari {$senderLabel}.",
                    'transaction'
                );
            }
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
            if ($transaction->type === 'tarik_tunai') {
                self::expireCashWithdrawalIfNeeded($transaction, $fcmService);
            } else {
                self::syncPendingFromMidtrans($transaction, $fcmService);
            }
        }

        return response()->json([
            'status' => 'success',
            'transaction' => $transaction->fresh(),
            'wallet' => Wallet::where('user_id', $request->user()->id)->first(),
        ]);
    }

    public function confirmWithdrawal(Request $request, Transaction $transaction, FcmService $fcmService, TransactionEmailService $emailService): JsonResponse
    {
        if ($transaction->user_id !== $request->user()->id) {
            return response()->json(['status' => 'error', 'message' => 'Akses ditolak.'], 403);
        }

        if ($transaction->type !== 'tarik_tunai') {
            return response()->json(['status' => 'error', 'message' => 'Transaksi ini bukan tarik tunai.'], 422);
        }

        $settled = self::settlePending($transaction, $fcmService, $emailService);
        if ($settled->status === 'failed') {
            $isExpired = filter_var($settled->metadata['expired'] ?? false, FILTER_VALIDATE_BOOLEAN);

            return response()->json([
                'status' => 'error',
                'message' => $isExpired
                    ? 'Kode token penarikan sudah hangus karena melewati batas waktu.'
                    : 'Saldo Xema Wallet tidak mencukupi untuk menyelesaikan penarikan.',
                'transaction' => $settled,
            ], 422);
        }

        return response()->json([
            'status' => 'success',
            'transaction' => $settled,
            'wallet' => Wallet::where('user_id', $request->user()->id)->first(),
        ]);
    }

    public static function expireCashWithdrawalIfNeeded(Transaction $transaction, ?FcmService $fcmService = null): Transaction
    {
        if ($transaction->type !== 'tarik_tunai' || $transaction->status !== 'pending') {
            return $transaction;
        }

        $expiresAtRaw = $transaction->metadata['expires_at'] ?? null;
        if (! is_string($expiresAtRaw) || trim($expiresAtRaw) === '') {
            return $transaction;
        }

        try {
            $expiresAt = \Illuminate\Support\Carbon::parse($expiresAtRaw);
        } catch (\Throwable) {
            return $transaction;
        }

        if (now()->lt($expiresAt)) {
            return $transaction;
        }

        $expiredNow = false;
        DB::transaction(function () use ($transaction, &$expiredNow) {
            $locked = Transaction::where('id', $transaction->id)->lockForUpdate()->first();
            if (! $locked || $locked->status !== 'pending' || $locked->type !== 'tarik_tunai') {
                return;
            }

            $meta = is_array($locked->metadata) ? $locked->metadata : [];
            $meta['expired'] = true;
            $meta['expired_at'] = now()->toIso8601String();
            $meta['failure_reason'] = 'Kode token penarikan hangus karena melewati batas waktu.';

            $locked->update([
                'status' => 'failed',
                'metadata' => $meta,
            ]);
            $expiredNow = true;
        });

        $fresh = $transaction->fresh();
        if ($expiredNow && $fresh && $fresh->user) {
            $code = (string) ($fresh->target_number ?? ($fresh->metadata['withdrawal_code'] ?? ''));
            $minutes = (int) ($fresh->metadata['expires_in_minutes'] ?? 15);
            ($fcmService ?? app(FcmService::class))->sendToUser(
                $fresh->user,
                'Token Tarik Tunai Hangus',
                "Kode token {$code} di {$fresh->provider} hangus karena melewati batas waktu {$minutes} menit. Saldo Xema Wallet tidak terpotong.",
                'transaction'
            );
        }

        return $fresh ?? $transaction;
    }

    public static function settlePending(Transaction $transaction, FcmService $fcmService, ?TransactionEmailService $emailService = null): Transaction
    {
        if ($transaction->type === 'tarik_tunai' && $transaction->status === 'pending') {
            $checked = self::expireCashWithdrawalIfNeeded($transaction, $fcmService);
            if ($checked->status !== 'pending') {
                return $checked;
            }
        }

        $settledNow = false;
        DB::transaction(function () use ($transaction, &$settledNow) {
            $locked = Transaction::where('id', $transaction->id)->lockForUpdate()->first();
            if (! $locked || $locked->status !== 'pending') {
                return;
            }

            $wallet = Wallet::where('user_id', $locked->user_id)->lockForUpdate()->first();
            if ($locked->type === 'tarik_tunai') {
                if (! $wallet || $wallet->balance < $locked->total_amount) {
                    $locked->update(['status' => 'failed']);

                    return;
                }
                $wallet->balance -= $locked->total_amount;
            } elseif ($locked->type === 'topup' && $wallet) {
                $wallet->balance += (int) $locked->amount;
            }

            $locked->update(['status' => 'success']);
            if ($wallet) {
                $wallet->xema_points += self::calculateXemaPoints($locked->type, (int) $locked->amount);
                $wallet->save();
            }
            $settledNow = true;
        });

        $fresh = $transaction->fresh();
        if ($settledNow && $fresh && $fresh->user) {
            $formattedAmount = number_format($fresh->total_amount, 0, ',', '.');
            $earnedPoints = self::calculateXemaPoints($fresh->type, (int) $fresh->amount);
            $pointsSuffix = $earnedPoints > 0
                ? ' Selamat, kamu mendapat +'.number_format($earnedPoints, 0, ',', '.').' Xema Poin!'
                : '';
            $fcmService->sendToUser(
                $fresh->user,
                'Transaksi Xema Berhasil',
                "{$fresh->title} senilai Rp {$formattedAmount} berhasil dibayar.{$pointsSuffix}",
                'transaction'
            );
            ($emailService ?? app(TransactionEmailService::class))->sendIfOutgoing($fresh->user, $fresh);
        }

        return $fresh ?? $transaction;
    }

    private static function calculatePulsaPromoPercent(int $pulsaSuccessCount): int
    {
        $nextOrder = $pulsaSuccessCount + 1;
        if ($nextOrder === 1) {
            return 30;
        }
        if ($nextOrder % 7 === 0) {
            return 20;
        }

        return 0;
    }

    public function pulsaPromo(Request $request): JsonResponse
    {
        $pulsaCount = Transaction::where('user_id', $request->user()->id)
            ->where('type', 'pulsa')
            ->where('status', 'success')
            ->count();

        return response()->json([
            'status' => 'success',
            'pulsa_success_count' => $pulsaCount,
            'next_purchase_number' => $pulsaCount + 1,
            'discount_percent' => self::calculatePulsaPromoPercent($pulsaCount),
        ]);
    }

    private static function calculateXemaPoints(string $type, int $amount): int
    {
        if (! in_array($type, ['pulsa', 'kuota'], true)) {
            return 0;
        }
        if ($amount < 25000) {
            return 1000;
        }
        if ($amount < 50000) {
            return 2500;
        }
        if ($amount < 100000) {
            return 5000;
        }

        return 10000;
    }

    public function transferRules(): JsonResponse
    {
        return response()->json([
            'admin_fee' => config('transfer.admin_fee'),
            'minimum_amount' => config('transfer.minimum_amount'),
            'banks' => config('transfer.banks'),
        ]);
    }

    private function storeBankTransfer(Request $request, FcmService $fcmService, TransactionPin $transactionPin, TransactionEmailService $emailService): JsonResponse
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
            $emailService->sendIfOutgoing($user, $transaction);
        }

        return response()->json([
            'status' => 'success',
            'transaction' => $transaction,
            'wallet' => $wallet,
        ], $created ? 201 : 200);
    }

    public function cashWithdrawalRules(Request $request): JsonResponse
    {
        $usedCount = Transaction::where('user_id', $request->user()->id)
            ->where('type', 'tarik_tunai')
            ->where('status', 'success')
            ->whereBetween('created_at', [now()->startOfMonth(), now()->endOfMonth()])
            ->count();
        $freeLimit = 20;
        $standardFee = 4000;

        return response()->json([
            'status' => 'success',
            'free_quota_limit' => $freeLimit,
            'used_count' => $usedCount,
            'remaining_free_quota' => max(0, $freeLimit - $usedCount),
            'standard_admin_fee' => $standardFee,
            'current_admin_fee' => $usedCount < $freeLimit ? 0 : $standardFee,
        ]);
    }

    private function storeCashWithdrawal(Request $request, FcmService $fcmService, TransactionPin $transactionPin, TransactionEmailService $emailService): JsonResponse
    {
        $channels = ['ATM BCA', 'Indomaret', 'Alfamart', 'Alfamidi', 'Alfamart / Alfamidi'];
        $atmNominals = [100000, 200000, 300000, 400000, 500000, 600000];

        $validated = $request->validate([
            'provider' => ['required', 'string', Rule::in($channels)],
            'amount' => ['required', 'integer', 'min:50000', 'max:5000000'],
            'quoted_admin_fee' => ['nullable', 'integer', 'min:0'],
            'request_id' => ['required', 'uuid'],
            'pin' => ['required', 'string', 'regex:/^[0-9]{6}$/D'],
        ], [
            'provider.in' => 'Kanal tarik tunai tidak dikenali.',
            'amount.min' => 'Minimal tarik tunai adalah Rp 50.000.',
        ]);

        $provider = $validated['provider'];
        $amount = (int) $validated['amount'];
        $isOutlet = in_array($provider, ['Indomaret', 'Alfamart', 'Alfamidi', 'Alfamart / Alfamidi'], true);

        if (! $isOutlet && ! in_array($amount, $atmNominals, true)) {
            throw ValidationException::withMessages([
                'amount' => 'Nominal tarik tunai ATM BCA harus 100.000 s.d. 600.000 (kelipatan 100.000).',
            ]);
        }
        if ($isOutlet && $amount % 50000 !== 0) {
            throw ValidationException::withMessages([
                'amount' => 'Nominal tarik tunai Indomaret/Alfamart harus minimal Rp 50.000 dan kelipatan Rp 50.000.',
            ]);
        }

        $user = $request->user();
        $transactionPin->verify($user, $validated['pin']);

        $reference = 'XM-TT-'.strtoupper(substr(hash('sha256', $user->id.':'.strtolower($validated['request_id'])), 0, 8));

        [$transaction, $wallet, $created] = DB::transaction(function () use ($user, $validated, $provider, $amount, $isOutlet, $reference) {
            $wallet = Wallet::where('user_id', $user->id)->lockForUpdate()->first();
            if (! $wallet) {
                throw ValidationException::withMessages(['wallet' => 'Saldo Xema belum tersedia.']);
            }

            $existing = Transaction::where('user_id', $user->id)->where('reference_no', $reference)->first();
            if ($existing) {
                if ($existing->provider !== $provider || $existing->amount !== $amount) {
                    abort(409, 'Nominal atau metode berbeda dari permintaan tarik tunai sebelumnya.');
                }

                return [$existing, $wallet, false];
            }

            $usedFreeCount = Transaction::where('user_id', $user->id)
                ->where('type', 'tarik_tunai')
                ->where('status', 'success')
                ->whereBetween('created_at', [now()->startOfMonth(), now()->endOfMonth()])
                ->count();
            $adminFee = $usedFreeCount < 20 ? 0 : 4000;
            $totalAmount = $amount + $adminFee;

            if (isset($validated['quoted_admin_fee']) && (int) $validated['quoted_admin_fee'] !== $adminFee) {
                abort(409, 'Biaya admin berubah. Muat ulang halaman Tarik Tunai.');
            }

            if ($wallet->balance < $totalAmount) {
                throw ValidationException::withMessages(['amount' => 'Saldo Xema Wallet tidak mencukupi untuk nominal dan biaya admin.']);
            }

            $withdrawalCode = ($isOutlet ? 'XM' : '').str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);
            $expiresMinutes = $isOutlet ? 60 : 15;

            $transaction = Transaction::create([
                'user_id' => $user->id,
                'reference_no' => $reference,
                'type' => 'tarik_tunai',
                'title' => 'Tarik Tunai '.$provider,
                'target_number' => $withdrawalCode,
                'provider' => $provider,
                'payment_method' => 'Saldo Xema Wallet',
                'amount' => $amount,
                'admin_fee' => $adminFee,
                'total_amount' => $totalAmount,
                'status' => 'pending',
                'metadata' => [
                    'withdrawal_code' => $withdrawalCode,
                    'channel_type' => $isOutlet ? 'outlet' : 'atm',
                    'expires_at' => now()->addMinutes($expiresMinutes)->toIso8601String(),
                    'expires_in_minutes' => $expiresMinutes,
                ],
            ]);

            return [$transaction, $wallet, true];
        }, 3);

        if ($created) {
            $code = (string) ($transaction->target_number ?? '');
            $fcmService->sendToUser(
                $user,
                'Kode Tarik Tunai Xema',
                "Gunakan token {$code} di {$provider} untuk menyelesaikan penarikan.",
                'transaction'
            );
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
        $provider = trim((string) $request->input('provider', ''));
        $rawChannel = strtolower(trim((string) $request->input('metadata.channel', '')));
        $channel = $rawChannel !== '' ? $rawChannel : null;
        $linkTitle = $provider !== '' ? 'Isi Saldo '.$provider : 'Isi Saldo Xema';

        $reference = 'XM-TOPUP-'.Str::upper(Str::random(24));
        $session = app(MidtransGatewayService::class)->createCheckoutLink(
            $reference,
            $amount,
            $user->email,
            $linkTitle,
            phone: $user->phone,
            strict: true,
            channel: $channel,
            customerName: $user->name
        );
        $transaction = Transaction::create([
            'user_id' => $user->id,
            'reference_no' => $reference,
            'type' => 'topup',
            'title' => $provider !== '' ? 'Isi Saldo '.$provider : 'Isi Saldo Midtrans',
            'provider' => $provider !== '' ? $provider : null,
            'payment_method' => 'Midtrans Sandbox Gateway',
            'amount' => $amount,
            'admin_fee' => 0,
            'total_amount' => $amount,
            'status' => 'pending',
            'payment_gateway_url' => $session['url'],
            'metadata' => [
                'gateway' => $session['mode'],
                'channel' => $channel,
            ],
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
            $paid = false;
            $failed = false;

            if ($result->status() === 403) {
                $fallbackStatus = app(MidtransGatewayService::class)->checkOrderStatus(
                    $transaction->reference_no,
                    $transaction->payment_gateway_url
                );
                $paid = in_array($fallbackStatus, ['settlement', 'capture'], true);
                $failed = in_array($fallbackStatus, ['expire', 'cancel', 'deny', 'failure'], true);
            } else {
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
                }

                // Fallback wajib untuk Payment Link / Snap jika parent order /v2 masih 404 atau masih pending
                if (! $paid && ! $failed && ! empty($transaction->payment_gateway_url)) {
                    $plStatus = app(MidtransGatewayService::class)->checkOrderStatus(
                        $transaction->reference_no,
                        $transaction->payment_gateway_url
                    );
                    $paid = in_array($plStatus, ['settlement', 'capture'], true);
                    $failed = in_array($plStatus, ['expire', 'cancel', 'deny', 'failure'], true);
                }
            }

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

        if ($credited) {
            $fcmService->sendToUser($user, 'Isi saldo berhasil', 'Pembayaran Midtrans terverifikasi.', 'transaction');
        }

        return response()->json([
            'status' => $transaction->status,
            'transaction' => $transaction,
            'wallet' => Wallet::where('user_id', $user->id)->first(),
        ]);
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

    public static function syncPendingFromMidtrans(Transaction $transaction, FcmService $fcmService): string
    {
        if ($transaction->status !== 'pending') {
            return (string) $transaction->status;
        }

        $remoteStatus = self::checkMidtransRemoteStatus(
            $transaction->reference_no,
            $transaction->payment_gateway_url
        );

        if (in_array($remoteStatus, ['settlement', 'capture'], true)) {
            $settled = self::settlePending($transaction, $fcmService);

            return (string) $settled->status;
        }

        if (in_array($remoteStatus, ['expire', 'cancel', 'deny', 'failure'], true)) {
            $transaction->update(['status' => 'failed']);

            return 'failed';
        }

        return 'pending';
    }

    private function checkMidtransTransactionStatus(string $orderId, ?string $gatewayUrl = null): ?string
    {
        return self::checkMidtransRemoteStatus($orderId, $gatewayUrl);
    }

    public function resolveMidtransMerchantId(Request $request, MidtransGatewayService $gateway): JsonResponse
    {
        $reference = trim((string) $request->query('reference', ''));
        $transaction = null;
        if ($reference !== '') {
            $transaction = Transaction::where('user_id', $request->user()->id)
                ->where('reference_no', $reference)
                ->first();
        }

        $merchantId = $gateway->resolveMerchantId(
            $transaction?->reference_no ?? ($reference !== '' ? $reference : null),
            $transaction?->payment_gateway_url
        );

        return response()->json([
            'status' => 'success',
            'merchant_id' => $merchantId,
        ]);
    }

    public static function checkMidtransRemoteStatus(string $orderId, ?string $gatewayUrl = null): ?string
    {
        return app(MidtransGatewayService::class)->checkOrderStatus($orderId, $gatewayUrl);
    }

    public static function resolveSnapStatusFromGatewayUrl(string $serverKey, ?string $gatewayUrl): ?string
    {
        return app(MidtransGatewayService::class)->resolveSnapStatusFromGatewayUrl($serverKey, $gatewayUrl);
    }

    private function createMidtransSnapUrl(
        string $orderId,
        int $grossAmount,
        string $email,
        string $itemName,
        bool $strict = false,
        ?string $phone = null
    ): string {
        return app(MidtransGatewayService::class)->createCheckoutLink(
            $orderId,
            $grossAmount,
            $email,
            $itemName,
            phone: $phone,
            strict: $strict
        )['url'];
    }
}
