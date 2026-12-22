<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PlnCustomer;
use App\Models\PlnTransaction;
use App\Models\Transaction;
use App\Models\Wallet;
use App\Services\FcmService;
use App\Services\TransactionEmailService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;

class PlnController extends Controller
{
    public const ADMIN_BANK = 1500;

    public function inquiry(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'idpel' => ['required', 'string'],
            'tipe_layanan' => ['required', 'string', 'in:PRABAYAR,PASCABAYAR'],
        ]);

        $resolved = $this->validateAndFindCustomer(
            trim($validated['idpel']),
            strtoupper($validated['tipe_layanan'])
        );

        if ($resolved instanceof JsonResponse) {
            return $resolved;
        }

        /** @var PlnCustomer $customer */
        $customer = $resolved;
        $nominalTagihan = (int) $customer->nominal_tagihan;
        $denda = (int) $customer->denda;
        $totalTagihan = $customer->tipe_layanan === PlnCustomer::SERVICE_PASCABAYAR
            ? $nominalTagihan + $denda + self::ADMIN_BANK
            : 0;

        return response()->json([
            'status' => 'success',
            'data' => [
                'idpel' => $customer->idpel,
                'nama_pelanggan_masked' => PlnCustomer::maskName($customer->nama_pelanggan),
                'tarif_daya' => $customer->tarif_daya,
                'tipe_layanan' => $customer->tipe_layanan,
                'periode_tagihan' => $customer->periode_tagihan,
                'jumlah_lembar' => (int) $customer->jumlah_lembar,
                'nominal_tagihan' => $nominalTagihan,
                'denda' => $denda,
                'admin_bank' => self::ADMIN_BANK,
                'total_bayar' => $totalTagihan,
                'status_lunas' => (bool) $customer->status_lunas,
            ],
        ]);
    }

    public function checkout(Request $request, FcmService $fcmService, TransactionEmailService $emailService): JsonResponse
    {
        $validated = $request->validate([
            'idpel' => ['required', 'string'],
            'tipe_layanan' => ['required', 'string', 'in:PRABAYAR,PASCABAYAR'],
            'nominal' => ['nullable', 'integer', 'min:1000'],
            'payment_method' => ['nullable', 'string', 'max:60'],
            'channel' => ['nullable', 'string', 'max:30'],
        ]);

        $idpel = trim($validated['idpel']);
        $tipeLayanan = strtoupper($validated['tipe_layanan']);
        $paymentMethod = trim((string) ($validated['payment_method'] ?? 'Midtrans Sandbox'));
        if ($paymentMethod === '') {
            $paymentMethod = 'Midtrans Sandbox';
        }
        $channel = strtolower(trim((string) ($validated['channel'] ?? '')));

        $isWalletPayment = stripos($paymentMethod, 'Saldo Xema') !== false;
        $isEwalletPayment = ! $isWalletPayment && stripos($paymentMethod, 'E-Wallet') !== false;
        $adminBank = $isWalletPayment ? 500 : ($isEwalletPayment ? 1000 : self::ADMIN_BANK);

        $resolved = $this->validateAndFindCustomer($idpel, $tipeLayanan);
        if ($resolved instanceof JsonResponse) {
            return $resolved;
        }

        /** @var PlnCustomer $customer */
        $customer = $resolved;
        if ($tipeLayanan === PlnCustomer::SERVICE_PRABAYAR) {
            if (empty($validated['nominal'])) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Nominal token PLN wajib dipilih.',
                ], 422);
            }
            $nominal = (int) $validated['nominal'];
        } else {
            $nominal = (int) $customer->nominal_tagihan + (int) $customer->denda;
        }

        $totalBayar = $nominal + $adminBank;
        $orderId = 'XEMA-PLN-' . date('YmdHis') . '-' . Str::upper(Str::random(4));
        $nomorReferensi = (string) random_int(10000000000, 99999999999);
        $user = Auth::guard('sanctum')->user();

        if ($isWalletPayment) {
            $txResult = DB::transaction(function () use (
                $user,
                $customer,
                $orderId,
                $tipeLayanan,
                $nominal,
                $adminBank,
                $totalBayar,
                $nomorReferensi,
                $paymentMethod
            ) {
                if ($user !== null && Schema::hasTable('wallets')) {
                    $wallet = Wallet::where('user_id', $user->id)->lockForUpdate()->first();
                    if ($wallet) {
                        if ($wallet->balance < $totalBayar) {
                            return ['error' => 'Saldo Xema Wallet tidak mencukupi.'];
                        }
                        $wallet->balance -= $totalBayar;
                        $wallet->xema_points += 100;
                        $wallet->save();
                    }
                }

                $tokenStroom = $tipeLayanan === PlnCustomer::SERVICE_PRABAYAR
                    ? PlnTransaction::generateTokenStroom()
                    : null;

                $plnTx = PlnTransaction::create([
                    'order_id' => $orderId,
                    'user_id' => $user?->id,
                    'idpel' => $customer->idpel,
                    'tipe_layanan' => $tipeLayanan,
                    'nominal' => $nominal,
                    'admin_bank' => $adminBank,
                    'total_bayar' => $totalBayar,
                    'status' => PlnTransaction::STATUS_SUCCESS,
                    'token_stroom' => $tokenStroom,
                    'nomor_referensi' => $nomorReferensi,
                    'midtrans_snap_token' => null,
                    'midtrans_redirect_url' => null,
                ]);

                if ($tipeLayanan === PlnCustomer::SERVICE_PASCABAYAR) {
                    $customer->update([
                        'status_lunas' => true,
                        'jumlah_lembar' => 0,
                        'nominal_tagihan' => 0,
                        'denda' => 0,
                    ]);
                }

                if ($user !== null && Schema::hasTable('transactions')) {
                    Transaction::updateOrCreate(
                        ['reference_no' => $orderId],
                        [
                            'user_id' => $user->id,
                            'type' => 'pln',
                            'title' => $tipeLayanan === PlnCustomer::SERVICE_PRABAYAR
                                ? 'Token Listrik PLN'
                                : 'Tagihan Listrik PLN',
                            'target_number' => $customer->idpel,
                            'provider' => 'PLN',
                            'payment_method' => $paymentMethod,
                            'amount' => $nominal,
                            'admin_fee' => $adminBank,
                            'total_amount' => $totalBayar,
                            'status' => 'success',
                            'metadata' => [
                                'token_stroom' => $tokenStroom,
                                'nomor_referensi' => $nomorReferensi,
                            ],
                        ]
                    );
                }

                return ['transaction' => $plnTx];
            });

            if (isset($txResult['error'])) {
                return response()->json([
                    'status' => 'error',
                    'message' => $txResult['error'],
                ], 422);
            }

            /** @var PlnTransaction $plnTransaction */
            $plnTransaction = $txResult['transaction'];
            if ($user) {
                $formatted = number_format($totalBayar, 0, ',', '.');
                $fcmService->sendToUser(
                    $user,
                    'Pembayaran PLN Berhasil',
                    "Transaksi PLN {$customer->idpel} senilai Rp {$formatted} berhasil dibayar dengan Saldo Xema.",
                    'transaction'
                );
                $linkedRegularTx = Transaction::where('reference_no', $orderId)->first();
                if ($linkedRegularTx) {
                    $emailService->sendIfOutgoing($user, $linkedRegularTx);
                }
            }

            return response()->json([
                'status' => 'success',
                'message' => 'Pembayaran PLN dengan Saldo Xema Wallet berhasil.',
                'transaction' => $plnTransaction,
                'customer' => [
                    'idpel' => $customer->idpel,
                    'nama_pelanggan_masked' => PlnCustomer::maskName($customer->nama_pelanggan),
                    'tarif_daya' => $customer->tarif_daya,
                    'periode_tagihan' => $customer->periode_tagihan,
                    'jumlah_lembar' => (int) $customer->jumlah_lembar,
                ],
            ], 201);
        }

        $snap = $this->createMidtransSnapTransaction(
            $orderId,
            $totalBayar,
            $user?->email ?? 'pelanggan@xema.id',
            $tipeLayanan === PlnCustomer::SERVICE_PRABAYAR
                ? "Token Listrik PLN {$customer->idpel}"
                : "Tagihan Listrik PLN {$customer->idpel}"
        );

        $plnTransaction = PlnTransaction::create([
            'order_id' => $orderId,
            'user_id' => $user?->id,
            'idpel' => $customer->idpel,
            'tipe_layanan' => $tipeLayanan,
            'nominal' => $nominal,
            'admin_bank' => $adminBank,
            'total_bayar' => $totalBayar,
            'status' => PlnTransaction::STATUS_PENDING,
            'token_stroom' => null,
            'nomor_referensi' => $nomorReferensi,
            'midtrans_snap_token' => $snap['token'],
            'midtrans_redirect_url' => $snap['redirect_url'],
        ]);

        if ($user !== null && Schema::hasTable('transactions')) {
            Transaction::updateOrCreate(
                ['reference_no' => $orderId],
                [
                    'user_id' => $user->id,
                    'type' => 'pln',
                    'title' => $tipeLayanan === PlnCustomer::SERVICE_PRABAYAR
                        ? 'Token Listrik PLN'
                        : 'Tagihan Listrik PLN',
                    'target_number' => $customer->idpel,
                    'provider' => 'PLN',
                    'payment_method' => $paymentMethod,
                    'amount' => $nominal,
                    'admin_fee' => $adminBank,
                    'total_amount' => $totalBayar,
                    'status' => 'pending',
                    'payment_gateway_url' => $snap['redirect_url'],
                    'metadata' => [
                        'channel' => $channel,
                        'nomor_referensi' => $nomorReferensi,
                        'await_payment' => true,
                    ],
                ]
            );
        }

        return response()->json([
            'status' => 'success',
            'message' => 'Transaksi PLN dibuat. Silakan selesaikan pembayaran.',
            'transaction' => $plnTransaction,
            'customer' => [
                'idpel' => $customer->idpel,
                'nama_pelanggan_masked' => PlnCustomer::maskName($customer->nama_pelanggan),
                'tarif_daya' => $customer->tarif_daya,
                'periode_tagihan' => $customer->periode_tagihan,
                'jumlah_lembar' => (int) $customer->jumlah_lembar,
            ],
        ], 201);
    }

    public function transactionStatus(string $orderId, FcmService $fcmService): JsonResponse
    {
        $plnTx = PlnTransaction::where('order_id', $orderId)->first();
        if (! $plnTx) {
            return response()->json([
                'status' => 'error',
                'message' => 'Transaksi PLN tidak ditemukan.',
            ], 404);
        }

        if ($plnTx->status === PlnTransaction::STATUS_PENDING) {
            $linkedRegularTx = Schema::hasTable('transactions')
                ? Transaction::where('reference_no', $plnTx->order_id)->first()
                : null;
            if ($linkedRegularTx && $linkedRegularTx->status === 'success') {
                $plnTx = $this->applyMidtransStatus($plnTx, 'settlement', $fcmService);
            } else {
                $remoteStatus = $this->fetchMidtransOrderStatus($plnTx->order_id, $plnTx->midtrans_redirect_url);
                if ($remoteStatus !== null) {
                    $plnTx = $this->applyMidtransStatus($plnTx, $remoteStatus, $fcmService);
                }
            }
        }

        $customer = PlnCustomer::where('idpel', $plnTx->idpel)->first();

        return response()->json([
            'status' => 'success',
            'transaction' => $plnTx,
            'customer' => $customer ? [
                'idpel' => $customer->idpel,
                'nama_pelanggan_masked' => PlnCustomer::maskName($customer->nama_pelanggan),
                'tarif_daya' => $customer->tarif_daya,
                'periode_tagihan' => $customer->periode_tagihan,
                'jumlah_lembar' => (int) $customer->jumlah_lembar,
            ] : null,
        ]);
    }

    public static function settleFromAdmin(PlnTransaction $plnTx, FcmService $fcmService): PlnTransaction
    {
        return (new self())->applyMidtransStatus($plnTx, 'settlement', $fcmService);
    }

    public static function syncFromMidtrans(PlnTransaction $plnTx, FcmService $fcmService): PlnTransaction
    {
        if ($plnTx->status !== PlnTransaction::STATUS_PENDING) {
            return $plnTx;
        }

        $instance = new self();
        $remoteStatus = $instance->fetchMidtransOrderStatus($plnTx->order_id, $plnTx->midtrans_redirect_url);
        if ($remoteStatus !== null) {
            return $instance->applyMidtransStatus($plnTx, $remoteStatus, $fcmService);
        }

        return $plnTx;
    }

    public function history(Request $request): JsonResponse
    {
        PlnCustomer::seedDefaultsIfEmpty();
        $tipe = strtoupper(trim((string) $request->query('tipe_layanan', '')));

        $rows = PlnTransaction::with('customer')
            ->where('status', PlnTransaction::STATUS_SUCCESS)
            ->when(
                in_array($tipe, [PlnCustomer::SERVICE_PRABAYAR, PlnCustomer::SERVICE_PASCABAYAR], true),
                fn ($q) => $q->where('tipe_layanan', $tipe)
            )
            ->latest()
            ->limit(20)
            ->get()
            ->map(fn (PlnTransaction $tx) => [
                'order_id' => $tx->order_id,
                'idpel' => $tx->idpel,
                'tipe_layanan' => $tx->tipe_layanan,
                'nama_pelanggan_masked' => $tx->customer
                    ? PlnCustomer::maskName($tx->customer->nama_pelanggan)
                    : 'PELANGGAN PLN',
                'nominal' => $tx->nominal,
                'total_bayar' => $tx->total_bayar,
                'created_at' => $tx->created_at?->toIso8601String(),
            ]);

        return response()->json([
            'status' => 'success',
            'data' => $rows,
        ]);
    }

    public function midtransWebhook(Request $request, FcmService $fcmService): JsonResponse
    {
        $orderId = (string) $request->input('order_id', '');
        $transactionStatus = strtolower((string) $request->input('transaction_status', ''));
        $statusCode = (string) $request->input('status_code', '');
        $grossAmount = (string) $request->input('gross_amount', '');
        $signatureKey = (string) $request->input('signature_key', '');

        if ($orderId === '' || $transactionStatus === '') {
            return response()->json([
                'status' => 'error',
                'message' => 'Payload webhook Midtrans tidak lengkap.',
            ], 422);
        }

        $serverKey = (string) env('MIDTRANS_SERVER_KEY', '');
        if ($serverKey !== '' && $signatureKey !== '') {
            $expected = hash('sha512', $orderId . $statusCode . $grossAmount . $serverKey);
            if (! hash_equals($expected, $signatureKey)) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Signature webhook Midtrans tidak valid.',
                ], 403);
            }
        }

        $plnTx = PlnTransaction::where('order_id', $orderId)->first();
        if ($plnTx) {
            $updated = $this->applyMidtransStatus($plnTx, $transactionStatus, $fcmService);
            return response()->json([
                'status' => 'success',
                'transaction' => $updated,
            ]);
        }

        $regularTx = Transaction::where('reference_no', $orderId)->first();
        if ($regularTx) {
            if (in_array($transactionStatus, ['settlement', 'capture'], true) && $regularTx->status === 'pending') {
                $regularTx = TransactionController::settlePending($regularTx, $fcmService);
            } elseif (in_array($transactionStatus, ['expire', 'cancel', 'deny', 'failure'], true)) {
                $regularTx->update(['status' => 'failed']);
            }
            return response()->json([
                'status' => 'success',
                'transaction' => $regularTx,
            ]);
        }

        return response()->json([
            'status' => 'error',
            'message' => 'Order ID tidak ditemukan.',
        ], 404);
    }

    private function validateAndFindCustomer(string $idpel, string $tipeLayanan): PlnCustomer|JsonResponse
    {
        $nowWib = Carbon::now('Asia/Jakarta');
        if ($nowWib->hour >= 23 || $nowWib->hour < 1) {
            return response()->json([
                'status' => 'error',
                'code' => 'PLN_CUTOFF',
                'message' => 'Layanan PLN sedang dalam masa cut-off harian (23.00 - 01.00 WIB). Silakan coba kembali setelah pukul 01.00 WIB.',
            ], 422);
        }

        if ($tipeLayanan === PlnCustomer::SERVICE_PRABAYAR) {
            if (! preg_match('/^\d{11,12}$/', $idpel)) {
                return response()->json([
                    'status' => 'error',
                    'code' => 'INVALID_IDPEL',
                    'message' => 'Nomor Meter / IDPEL Token harus berupa 11–12 digit angka.',
                ], 422);
            }
        } else {
            if (! preg_match('/^\d{12}$/', $idpel)) {
                return response()->json([
                    'status' => 'error',
                    'code' => 'INVALID_IDPEL',
                    'message' => 'IDPEL Tagihan harus berupa 12 digit angka.',
                ], 422);
            }
        }

        PlnCustomer::seedDefaultsIfEmpty();
        $customer = PlnCustomer::where('idpel', $idpel)
            ->where('tipe_layanan', $tipeLayanan)
            ->first();

        if (! $customer) {
            return response()->json([
                'status' => 'error',
                'code' => 'IDPEL_NOT_FOUND',
                'message' => 'Nomor Meter / IDPEL tidak ditemukan atau tidak sesuai jenis layanan.',
            ], 404);
        }

        if ($tipeLayanan === PlnCustomer::SERVICE_PASCABAYAR) {
            if ($customer->status_lunas) {
                return response()->json([
                    'status' => 'error',
                    'code' => 'ALREADY_PAID',
                    'message' => 'Tagihan listrik untuk IDPEL ini sudah lunas.',
                ], 422);
            }
            if ((int) $customer->jumlah_lembar > 4) {
                return response()->json([
                    'status' => 'error',
                    'code' => 'ARREARS_LIMIT',
                    'message' => 'Tunggakan lebih dari 4 lembar tagihan. Pembayaran hanya dapat dilakukan di loket PLN.',
                ], 422);
            }
        }

        return $customer;
    }

    private function applyMidtransStatus(
        PlnTransaction $plnTx,
        string $transactionStatus,
        FcmService $fcmService
    ): PlnTransaction {
        $settledNow = false;

        DB::transaction(function () use ($plnTx, $transactionStatus, &$settledNow) {
            $locked = PlnTransaction::where('id', $plnTx->id)->lockForUpdate()->first();
            if (! $locked) {
                return;
            }

            if (in_array($transactionStatus, ['settlement', 'capture'], true)) {
                if ($locked->status === PlnTransaction::STATUS_SUCCESS) {
                    return;
                }

                $tokenStroom = $locked->token_stroom;
                if ($locked->tipe_layanan === PlnCustomer::SERVICE_PRABAYAR && empty($tokenStroom)) {
                    $tokenStroom = PlnTransaction::generateTokenStroom();
                }

                $locked->update([
                    'status' => PlnTransaction::STATUS_SUCCESS,
                    'token_stroom' => $tokenStroom,
                ]);

                if ($locked->tipe_layanan === PlnCustomer::SERVICE_PASCABAYAR) {
                    PlnCustomer::where('idpel', $locked->idpel)->update([
                        'status_lunas' => true,
                        'jumlah_lembar' => 0,
                        'nominal_tagihan' => 0,
                        'denda' => 0,
                    ]);
                }

                if ($locked->user_id !== null) {
                    if (Schema::hasTable('wallets')) {
                        $wallet = Wallet::where('user_id', $locked->user_id)->lockForUpdate()->first();
                        if ($wallet) {
                            $wallet->xema_points += 100;
                            $wallet->save();
                        }
                    }
                    if (Schema::hasTable('transactions')) {
                        $existingTx = Transaction::where('reference_no', $locked->order_id)->first();
                        Transaction::updateOrCreate(
                            ['reference_no' => $locked->order_id],
                            [
                                'user_id' => $locked->user_id,
                                'type' => 'pln',
                                'title' => $locked->tipe_layanan === PlnCustomer::SERVICE_PRABAYAR
                                    ? 'Token Listrik PLN'
                                    : 'Tagihan Listrik PLN',
                                'target_number' => $locked->idpel,
                                'provider' => 'PLN',
                                'payment_method' => $existingTx?->payment_method ?? 'Midtrans Sandbox',
                                'amount' => $locked->nominal,
                                'admin_fee' => $locked->admin_bank,
                                'total_amount' => $locked->total_bayar,
                                'status' => 'success',
                                'payment_gateway_url' => $locked->midtrans_redirect_url,
                                'metadata' => [
                                    'token_stroom' => $tokenStroom,
                                    'nomor_referensi' => $locked->nomor_referensi,
                                ],
                            ]
                        );
                    }
                }

                $settledNow = true;
            } elseif ($transactionStatus === 'expire' && $locked->status === PlnTransaction::STATUS_PENDING) {
                $locked->update(['status' => PlnTransaction::STATUS_EXPIRED]);
            } elseif (
                in_array($transactionStatus, ['cancel', 'deny', 'failure'], true)
                && $locked->status === PlnTransaction::STATUS_PENDING
            ) {
                $locked->update(['status' => PlnTransaction::STATUS_FAILED]);
            }
        });

        $fresh = $plnTx->fresh();
        if ($settledNow && $fresh && $fresh->user) {
            $formatted = number_format($fresh->total_bayar, 0, ',', '.');
            $fcmService->sendToUser(
                $fresh->user,
                'Pembayaran PLN Berhasil',
                "Transaksi PLN {$fresh->idpel} senilai Rp {$formatted} berhasil diselesaikan.",
                'transaction'
            );
            $linkedRegularTx = Transaction::where('reference_no', $fresh->order_id)->first();
            if ($linkedRegularTx) {
                app(TransactionEmailService::class)->sendIfOutgoing($fresh->user, $linkedRegularTx);
            }
        }

        return $fresh ?? $plnTx;
    }

    /**
     * @return array{token: string, redirect_url: string}
     */
    private function createMidtransSnapTransaction(
        string $orderId,
        int $grossAmount,
        string $email,
        string $itemName
    ): array {
        $serverKey = (string) env('MIDTRANS_SERVER_KEY', '');
        if ($serverKey !== '') {
            try {
                $response = Http::withBasicAuth($serverKey, '')
                    ->acceptJson()
                    ->timeout(10)
                    ->post('https://app.sandbox.midtrans.com/snap/v1/transactions', [
                        'transaction_details' => [
                            'order_id' => $orderId,
                            'gross_amount' => $grossAmount,
                        ],
                        'customer_details' => [
                            'email' => $email,
                        ],
                        'item_details' => [[
                            'id' => $orderId,
                            'price' => $grossAmount,
                            'quantity' => 1,
                            'name' => Str::limit($itemName, 45),
                        ]],
                        'callbacks' => [
                            'finish' => 'https://xema.local/pln/finish',
                        ],
                    ]);

                if ($response->successful() && $response->json('token')) {
                    return [
                        'token' => (string) $response->json('token'),
                        'redirect_url' => (string) ($response->json('redirect_url')
                            ?? "https://app.sandbox.midtrans.com/snap/v2/vtweb/{$response->json('token')}"),
                    ];
                }
            } catch (\Throwable) {
                // Jatuh ke token sandbox simulasi jika jaringan/sandbox tidak terjangkau
            }
        }

        $fallbackToken = 'snap-sandbox-' . Str::lower(Str::random(16));
        return [
            'token' => $fallbackToken,
            'redirect_url' => "https://app.sandbox.midtrans.com/snap/v2/vtweb/{$fallbackToken}",
        ];
    }

    private function fetchMidtransOrderStatus(string $orderId, ?string $gatewayUrl = null): ?string
    {
        $serverKey = (string) env('MIDTRANS_SERVER_KEY', '');
        if ($serverKey === '') {
            return null;
        }

        try {
            $response = Http::withBasicAuth($serverKey, '')
                ->acceptJson()
                ->timeout(7)
                ->get('https://api.sandbox.midtrans.com/v2/'.rawurlencode($orderId).'/status');

            if ($response->successful() && is_string($response->json('transaction_status'))) {
                $normalized = strtolower((string) $response->json('transaction_status'));
                if ($normalized === 'capture') {
                    $fraudStatus = strtolower((string) ($response->json('fraud_status') ?? 'accept'));
                    if ($fraudStatus !== 'accept') {
                        return 'pending';
                    }
                }

                return $normalized;
            }

            if ($response->status() === 403) {
                return TransactionController::resolveSnapStatusFromGatewayUrl($serverKey, $gatewayUrl);
            }
        } catch (\Throwable) {
            return null;
        }

        return null;
    }
}
