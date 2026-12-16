<?php

namespace App\Services;

use App\Models\PushNotification;
use App\Models\User;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class FcmService
{
    /**
     * Mengirim Push Notification via Firebase Cloud Messaging HTTP v1 API
     * menggunakan Service Account JSON (jika tersedia) dan mencatat riwayat ke database.
     */
    public function sendToUser(User $user, string $title, string $body, string $type = 'transaction'): PushNotification
    {
        $fcmStatus = 'simulated';

        if (! empty($user->fcm_token)) {
            $sent = $this->dispatchFcmV1($user->fcm_token, $title, $body, $type);
            $fcmStatus = $sent ? 'sent' : 'failed';
        }

        return PushNotification::create([
            'user_id' => $user->id,
            'title' => $title,
            'body' => $body,
            'type' => $type,
            'is_read' => false,
            'fcm_status' => $fcmStatus,
        ]);
    }

    private function dispatchFcmV1(string $deviceToken, string $title, string $body, string $type): bool
    {
        $keyPath = storage_path('app/firebase-service-account.json');
        if (! is_file($keyPath)) {
            return false;
        }

        try {
            $serviceAccount = json_decode(file_get_contents($keyPath), true);
            if (! is_array($serviceAccount) || empty($serviceAccount['private_key']) || empty($serviceAccount['client_email']) || empty($serviceAccount['project_id'])) {
                return false;
            }

            $accessToken = $this->fetchGoogleAccessToken($serviceAccount);
            if (! $accessToken) {
                return false;
            }

            $projectId = $serviceAccount['project_id'];
            $endpoint = "https://fcm.googleapis.com/v1/projects/{$projectId}/messages:send";

            $response = Http::withToken($accessToken)
                ->timeout(5)
                ->post($endpoint, [
                    'message' => [
                        'token' => $deviceToken,
                        'notification' => [
                            'title' => $title,
                            'body' => $body,
                        ],
                        'data' => [
                            'type' => $type,
                        ],
                        'android' => [
                            'priority' => 'high',
                            'notification' => [
                                'channel_id' => 'xema_high_importance_channel',
                            ],
                        ],
                    ],
                ]);

            return $response->successful();
        } catch (\Throwable $e) {
            Log::warning('FCM v1 dispatch gagal: ' . $e->getMessage());
            return false;
        }
    }

    private function fetchGoogleAccessToken(array $serviceAccount): ?string
    {
        $now = time();
        $header = $this->base64UrlEncode(json_encode(['alg' => 'RS256', 'typ' => 'JWT']));
        $claims = $this->base64UrlEncode(json_encode([
            'iss' => $serviceAccount['client_email'],
            'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
            'aud' => $serviceAccount['token_uri'] ?? 'https://oauth2.googleapis.com/token',
            'iat' => $now,
            'exp' => $now + 3600,
        ]));

        $signatureInput = "{$header}.{$claims}";
        $signature = '';
        $signed = openssl_sign($signatureInput, $signature, $serviceAccount['private_key'], OPENSSL_ALGO_SHA256);
        if (! $signed) {
            return null;
        }

        $jwt = $signatureInput . '.' . $this->base64UrlEncode($signature);
        $tokenUri = $serviceAccount['token_uri'] ?? 'https://oauth2.googleapis.com/token';

        $response = Http::asForm()->timeout(5)->post($tokenUri, [
            'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
            'assertion' => $jwt,
        ]);

        if (! $response->successful()) {
            return null;
        }

        return $response->json('access_token');
    }

    private function base64UrlEncode(string $data): string
    {
        return rtrim(strtr(base64_encode($data), '+/', '-_'), '=');
    }
}
