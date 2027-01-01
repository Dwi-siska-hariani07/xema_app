<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;

class MidtransGatewayService
{
    private const PAYMENT_LINK_ENDPOINT = 'https://api.sandbox.midtrans.com/v1/payment-links';

    private const SNAP_ENDPOINT = 'https://app.sandbox.midtrans.com/snap/v1/transactions';

    private const STATUS_BASE_URL = 'https://api.sandbox.midtrans.com/v2/';

    /**
     * Memetakan kode channel Xema menjadi daftar `enabled_payments` Midtrans.
     *
     * @return array<int, string>|null
     */
    public static function mapChannelToEnabledPayments(?string $channel): ?array
    {
        $normalized = strtolower(trim((string) $channel));

        return match ($normalized) {
            'bca' => ['bca_va'],
            'mandiri' => ['echannel'],
            'bri' => ['bri_va'],
            'bni' => ['bni_va'],
            'bsi' => ['bsi_va'],
            'cimb' => ['cimb_va'],
            'permata' => ['permata_va'],
            'seabank' => ['seabank_va'],
            'indomaret' => ['indomaret'],
            'alfamart' => ['alfamart'],
            'cstore' => ['cstore'],
            'gopay' => ['gopay'],
            'dana' => ['dana'],
            'ovo' => ['ovo'],
            'shopeepay' => ['shopeepay'],
            'qris' => ['other_qris', 'gopay'],
            default => null,
        };
    }

    /**
     * Membuat link pembayaran Midtrans dengan prioritas Payment Link API (/v1/payment-links),
     * dan fallback ke Snap (/snap/v1/transactions) apabila akses Payment Link API masih ditolak (403).
     *
     * @return array{url: string, token: ?string, mode: string}
     */
    public function createCheckoutLink(
        string $orderId,
        int $grossAmount,
        string $email,
        string $itemName,
        ?string $phone = null,
        string $finishUrl = 'https://xema.local/payment/finish',
        bool $strict = false,
        ?string $channel = null
    ): array {
        $serverKey = (string) env('MIDTRANS_SERVER_KEY', '');
        $safeEmail = $email !== '' ? $email : 'pelanggan@xema.id';

        if ($serverKey !== '') {
            $paymentLink = $this->tryCreatePaymentLink($serverKey, $orderId, $grossAmount, $safeEmail, $itemName, $phone, $finishUrl, $channel);
            if ($paymentLink !== null) {
                return [
                    'url' => $paymentLink,
                    'token' => null,
                    'mode' => 'midtrans_payment_link',
                ];
            }

            $snap = $this->tryCreateSnap($serverKey, $orderId, $grossAmount, $safeEmail, $itemName, $phone, $finishUrl);
            if ($snap !== null) {
                return [
                    'url' => $snap['redirect_url'],
                    'token' => $snap['token'],
                    'mode' => 'midtrans_snap_sandbox',
                ];
            }
        }

        abort_if($strict, 502, 'Checkout Midtrans Sandbox belum bisa dibuat.');

        $fallbackToken = 'snap-sandbox-' . Str::lower(Str::random(16));

        return [
            'url' => "https://app.sandbox.midtrans.com/snap/v2/vtweb/{$orderId}",
            'token' => $fallbackToken,
            'mode' => 'midtrans_snap_sandbox',
        ];
    }

    /**
     * Memeriksa status transaksi di Midtrans (/v2 status -> /v1/payment-links -> Snap redirect token fallback).
     */
    public function checkOrderStatus(string $orderId, ?string $gatewayUrl = null): ?string
    {
        $serverKey = (string) env('MIDTRANS_SERVER_KEY', '');
        if ($serverKey === '') {
            return null;
        }

        try {
            $v2 = $this->fetchV2Status($serverKey, $orderId);
            if ($v2['status'] !== null) {
                return $v2['status'];
            }

            // Jika transaksi dibuat lewat Payment Link dan status /v2 belum terbentuk (mis. 404), cek detail Payment Link
            if ($v2['http_status'] === 404 || ($gatewayUrl !== null && str_contains($gatewayUrl, 'payment-links'))) {
                $plStatus = $this->checkPaymentLinkOrderStatus($serverKey, $orderId);
                if ($plStatus !== null) {
                    return $plStatus;
                }
            }

            if ($v2['http_status'] === 403) {
                return $this->resolveSnapStatusFromGatewayUrl($serverKey, $gatewayUrl);
            }
        } catch (\Throwable) {
            return null;
        }

        return null;
    }

    /**
     * Memeriksa status order pada endpoint Core/Snap /v2/{orderId}/status.
     *
     * @return array{status: ?string, http_status: int}
     */
    private function fetchV2Status(string $serverKey, string $orderId): array
    {
        try {
            $response = Http::withBasicAuth($serverKey, '')
                ->acceptJson()
                ->timeout(7)
                ->get(self::STATUS_BASE_URL . rawurlencode($orderId) . '/status');

            $normalized = null;
            if ($response->successful()) {
                $normalized = $this->normalizeMidtransStatus(
                    $response->json('transaction_status'),
                    $response->json('fraud_status')
                );
            }

            return [
                'status' => $normalized,
                'http_status' => $response->status(),
            ];
        } catch (\Throwable) {
            return [
                'status' => null,
                'http_status' => 0,
            ];
        }
    }

    /**
     * Memeriksa status sesi Snap langsung menggunakan redirect token saat endpoint /v2 mengembalikan 403.
     */
    public function resolveSnapStatusFromGatewayUrl(string $serverKey, ?string $gatewayUrl): ?string
    {
        if (! is_string($gatewayUrl)
            || preg_match('/\/snap\/v\d+\/redirection\/([A-Za-z0-9\-]+)/', $gatewayUrl, $matches) !== 1
        ) {
            return null;
        }

        try {
            $snapResp = Http::withBasicAuth($serverKey, '')
                ->acceptJson()
                ->timeout(7)
                ->get('https://app.sandbox.midtrans.com/snap/v1/transactions/' . rawurlencode($matches[1]));

            if ($snapResp->status() === 409) {
                $messages = strtolower(implode(' ', (array) $snapResp->json('error_messages', [])));
                if (str_contains($messages, 'succeed') || str_contains($messages, 'settled')) {
                    return 'settlement';
                }
                if (str_contains($messages, 'expired')) {
                    return 'expire';
                }
                if (str_contains($messages, 'cancel') || str_contains($messages, 'deny')) {
                    return 'cancel';
                }
            }
        } catch (\Throwable) {
            return null;
        }

        return null;
    }

    private function tryCreatePaymentLink(
        string $serverKey,
        string $orderId,
        int $grossAmount,
        string $email,
        string $itemName,
        ?string $phone,
        string $finishUrl,
        ?string $channel = null
    ): ?string {
        try {
            $customerDetails = ['email' => $email];
            if (! empty($phone)) {
                $customerDetails['phone'] = $phone;
            }

            $payload = [
                'transaction_details' => [
                    'order_id' => $orderId,
                    'gross_amount' => $grossAmount,
                    'payment_link_id' => $orderId,
                ],
                'customer_required' => false,
                'customer_details' => $customerDetails,
                'item_details' => [[
                    'id' => $orderId,
                    'price' => $grossAmount,
                    'quantity' => 1,
                    'name' => Str::limit($itemName, 45),
                ]],
                'callbacks' => [
                    'finish' => $finishUrl,
                ],
                'usage_limit' => 1,
                'expiry' => [
                    'duration' => 15,
                    'unit' => 'minutes',
                ],
            ];

            $enabledPayments = self::mapChannelToEnabledPayments($channel);
            if ($enabledPayments !== null) {
                $payload['enabled_payments'] = $enabledPayments;
            }

            $response = Http::withBasicAuth($serverKey, '')
                ->acceptJson()
                ->timeout(10)
                ->post(self::PAYMENT_LINK_ENDPOINT, $payload);

            // Jika channel bank tertentu belum aktif di Midtrans Sandbox, ulangi tanpa filter enabled_payments agar tetap masuk Payment Link
            if (! $response->successful()
                && isset($payload['enabled_payments'])
                && $response->status() >= 400
                && $response->status() < 500
                && ! in_array($response->status(), [401, 403], true)) {
                unset($payload['enabled_payments']);
                $response = Http::withBasicAuth($serverKey, '')
                    ->acceptJson()
                    ->timeout(10)
                    ->post(self::PAYMENT_LINK_ENDPOINT, $payload);
            }

            if ($response->successful() && is_string($response->json('payment_url')) && $response->json('payment_url') !== '') {
                return (string) $response->json('payment_url');
            }
        } catch (\Throwable) {
            return null;
        }

        return null;
    }

    /**
     * @return array{token: ?string, redirect_url: string}|null
     */
    private function tryCreateSnap(
        string $serverKey,
        string $orderId,
        int $grossAmount,
        string $email,
        string $itemName,
        ?string $phone,
        string $finishUrl
    ): ?array {
        try {
            $customerDetails = ['email' => $email];
            if (! empty($phone)) {
                $customerDetails['phone'] = $phone;
            }

            $response = Http::withBasicAuth($serverKey, '')
                ->acceptJson()
                ->timeout(10)
                ->post(self::SNAP_ENDPOINT, [
                    'transaction_details' => [
                        'order_id' => $orderId,
                        'gross_amount' => $grossAmount,
                    ],
                    'customer_details' => $customerDetails,
                    'item_details' => [[
                        'id' => $orderId,
                        'price' => $grossAmount,
                        'quantity' => 1,
                        'name' => Str::limit($itemName, 45),
                    ]],
                    'callbacks' => [
                        'finish' => $finishUrl,
                    ],
                ]);

            if ($response->successful() && ($response->json('redirect_url') || $response->json('token'))) {
                $token = $response->json('token') ? (string) $response->json('token') : null;
                $redirectUrl = (string) ($response->json('redirect_url')
                    ?? "https://app.sandbox.midtrans.com/snap/v2/vtweb/{$token}");

                return [
                    'token' => $token,
                    'redirect_url' => $redirectUrl,
                ];
            }
        } catch (\Throwable) {
            return null;
        }

        return null;
    }

    private function checkPaymentLinkOrderStatus(string $serverKey, string $orderId): ?string
    {
        try {
            $response = Http::withBasicAuth($serverKey, '')
                ->acceptJson()
                ->timeout(7)
                ->get(self::PAYMENT_LINK_ENDPOINT . '/' . rawurlencode($orderId));

            if (! $response->successful()) {
                return null;
            }

            $directStatus = $this->normalizeMidtransStatus(
                $response->json('last_payment.transaction_status')
                    ?? $response->json('last_snap_transaction_status')
                    ?? $response->json('transaction_status'),
                $response->json('last_payment.fraud_status')
            );
            if (in_array($directStatus, ['settlement', 'capture'], true)) {
                return $directStatus;
            }

            $fallbackStatus = $directStatus;
            $purchases = $response->json('purchases');
            if (is_array($purchases)) {
                foreach (array_reverse($purchases) as $purchase) {
                    if (! is_array($purchase)) {
                        continue;
                    }

                    $purchaseStatus = $this->normalizeMidtransStatus(
                        $purchase['payment_status'] ?? $purchase['transaction_status'] ?? null,
                        $purchase['fraud_status'] ?? null
                    );
                    if (in_array($purchaseStatus, ['settlement', 'capture'], true)) {
                        return $purchaseStatus;
                    }
                    if ($fallbackStatus === null && $purchaseStatus !== null) {
                        $fallbackStatus = $purchaseStatus;
                    }

                    $childOrderId = trim((string) ($purchase['order_id'] ?? ''));
                    if ($childOrderId !== '' && $childOrderId !== $orderId) {
                        $childV2 = $this->fetchV2Status($serverKey, $childOrderId);
                        if (in_array($childV2['status'], ['settlement', 'capture'], true)) {
                            return $childV2['status'];
                        }
                        if ($childV2['status'] !== null && ($fallbackStatus === null || $fallbackStatus === 'pending')) {
                            $fallbackStatus = $childV2['status'];
                        }
                    }
                }
            }

            return $fallbackStatus;
        } catch (\Throwable) {
            return null;
        }
    }

    private function normalizeMidtransStatus(mixed $rawStatus, mixed $fraudStatus = null): ?string
    {
        if (! is_string($rawStatus) || trim($rawStatus) === '') {
            return null;
        }

        $normalized = strtolower(trim($rawStatus));
        if ($normalized === 'capture') {
            $fraud = strtolower((string) ($fraudStatus ?? 'accept'));
            if ($fraud !== 'accept') {
                return 'pending';
            }
        }

        return $normalized;
    }
}
