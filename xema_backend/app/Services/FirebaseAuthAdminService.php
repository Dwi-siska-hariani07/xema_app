<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class FirebaseAuthAdminService
{
    /**
     * Memperbarui password akun Firebase Auth agar tetap sinkron dengan password reset Laravel.
     *
     * @return array{ok: bool, message: string}
     */
    public function updateUserPassword(string $email, ?string $firebaseUid, string $newPassword): array
    {
        $keyPath = storage_path('app/firebase-service-account.json');
        if (! is_file($keyPath)) {
            return ['ok' => true, 'message' => 'Service account Firebase belum tersedia, sinkronisasi Firebase dilewati.'];
        }

        try {
            $serviceAccount = json_decode((string) file_get_contents($keyPath), true);
            if (! is_array($serviceAccount)
                || empty($serviceAccount['private_key'])
                || empty($serviceAccount['client_email'])
                || empty($serviceAccount['project_id'])) {
                return ['ok' => true, 'message' => 'Konfigurasi service account Firebase tidak lengkap, dilewati.'];
            }

            $accessToken = $this->fetchGoogleAccessToken($serviceAccount);
            if (! $accessToken) {
                return ['ok' => false, 'message' => 'Gagal menghubungi layanan otorisasi Firebase.'];
            }

            $projectId = $serviceAccount['project_id'];
            $uid = trim((string) $firebaseUid);

            if ($uid === '') {
                $lookup = Http::withToken($accessToken)
                    ->connectTimeout(5)
                    ->timeout(10)
                    ->post("https://identitytoolkit.googleapis.com/v1/projects/{$projectId}/accounts:lookup", [
                        'email' => [strtolower(trim($email))],
                    ]);

                if ($lookup->successful()) {
                    $uid = (string) ($lookup->json('users.0.localId') ?? '');
                }
            }

            if ($uid === '') {
                return ['ok' => true, 'message' => 'Akun belum terhubung ke Firebase Auth.'];
            }

            $update = Http::withToken($accessToken)
                ->connectTimeout(5)
                ->timeout(10)
                ->post("https://identitytoolkit.googleapis.com/v1/projects/{$projectId}/accounts:update", [
                    'localId' => $uid,
                    'password' => $newPassword,
                ]);

            if (! $update->successful()) {
                Log::warning('Gagal update password Firebase Auth', [
                    'email' => $email,
                    'status' => $update->status(),
                    'body' => $update->body(),
                ]);

                return ['ok' => false, 'message' => 'Gagal memperbarui password di Firebase Auth.'];
            }

            return ['ok' => true, 'message' => 'Password Firebase Auth berhasil diperbarui.'];
        } catch (\Throwable $e) {
            Log::warning('Exception update password Firebase Auth: ' . $e->getMessage(), ['email' => $email]);

            return ['ok' => false, 'message' => 'Koneksi ke Firebase Auth bermasalah saat reset password.'];
        }
    }

    private function fetchGoogleAccessToken(array $serviceAccount): ?string
    {
        $now = time();
        $header = $this->base64UrlEncode((string) json_encode(['alg' => 'RS256', 'typ' => 'JWT']));
        $claims = $this->base64UrlEncode((string) json_encode([
            'iss' => $serviceAccount['client_email'],
            'scope' => 'https://www.googleapis.com/auth/identitytoolkit',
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

        $response = Http::asForm()
            ->connectTimeout(5)
            ->timeout(10)
            ->post($tokenUri, [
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
