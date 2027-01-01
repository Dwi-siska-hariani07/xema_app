<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class FirebaseMobileAuthTest extends TestCase
{
    use RefreshDatabase;

    public function test_mobile_login_sets_up_pin_and_issues_a_token_for_wallet_requests(): void
    {
        config(['services.firebase.auth_api_key' => 'firebase-test-key']);
        Http::preventStrayRequests();
        Http::fake([
            'https://identitytoolkit.googleapis.com/v1/accounts:lookup*' => Http::response([
                'users' => [['localId' => 'test-firebase-user', 'email' => 'wallet@example.test', 'emailVerified' => true]],
            ]),
        ]);

        $profile = ['firebase_id_token' => 'firebase-test-token', 'name' => 'Xema Test', 'auth_provider' => 'email'];
        $this->postJson('/api/auth/firebase-sync', $profile)
            ->assertConflict()->assertJsonPath('status', 'pin_setup');

        $response = $this->postJson('/api/auth/firebase-sync', $profile + ['pin' => '012345']);
        $response->assertOk()->assertJsonPath('status', 'success')
            ->assertJsonPath('user.email', 'wallet@example.test')
            ->assertJsonPath('user.wallet.gold_grams', 0)
            ->assertJsonMissingPath('user.pin_hash');

        $headers = ['Authorization' => 'Bearer '.$response->json('token')];
        $this->getJson('/api/wallet', $headers)->assertOk()->assertJsonPath('status', 'success');
        $this->getJson('/api/transactions', $headers)->assertOk()->assertJsonPath('status', 'success');
        $this->getJson('/api/notifications', $headers)->assertOk()->assertJsonPath('status', 'success');

        Http::assertSent(fn (Request $request): bool => $request['idToken'] === 'firebase-test-token');
        $this->assertDatabaseCount('wallets', 1);
    }

    public function test_unverified_firebase_email_cannot_create_a_wallet_session(): void
    {
        config(['services.firebase.auth_api_key' => 'firebase-test-key']);
        Http::preventStrayRequests();
        Http::fake([
            'https://identitytoolkit.googleapis.com/v1/accounts:lookup*' => Http::response([
                'users' => [['localId' => 'unverified-user', 'email' => 'unverified@example.test', 'emailVerified' => false]],
            ]),
        ]);

        $this->postJson('/api/auth/firebase-sync', ['firebase_id_token' => 'unverified-token', 'pin' => '012345'])
            ->assertForbidden();
        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->assertDatabaseCount('wallets', 0);
    }

    public function test_orphan_firebase_sync_requires_verified_otp_and_unregistered_mysql_user(): void
    {
        $email = 'orphan@example.test';

        $this->postJson('/api/auth/signup-otp/sync-firebase', [
            'email' => $email,
            'password' => 'Xema2027',
        ])->assertForbidden();

        \Illuminate\Support\Facades\Cache::put('xema_signup_verified:'.$email, true, now()->addMinutes(10));

        $this->postJson('/api/auth/signup-otp/sync-firebase', [
            'email' => $email,
            'password' => 'Xema2027',
        ])->assertOk()->assertJsonPath('status', 'success');

        \App\Models\User::factory()->create(['email' => $email]);

        $this->postJson('/api/auth/signup-otp/sync-firebase', [
            'email' => $email,
            'password' => 'Xema2027',
        ])->assertStatus(422);
    }

    public function test_profile_avatar_and_ktp_persist_across_relogin(): void
    {
        config(['services.firebase.auth_api_key' => 'firebase-test-key']);
        Http::preventStrayRequests();
        Http::fake([
            'https://identitytoolkit.googleapis.com/v1/accounts:lookup*' => Http::response([
                'users' => [['localId' => 'profile-uid-1', 'email' => 'annisa@example.test', 'emailVerified' => true]],
            ]),
        ]);

        $login1 = $this->postJson('/api/auth/firebase-sync', [
            'firebase_id_token' => 'tok-1',
            'name' => 'Liandess',
            'pin' => '123456',
            'auth_provider' => 'email',
        ])->assertOk();

        $headers1 = ['Authorization' => 'Bearer '.$login1->json('token')];
        $avatarSample = base64_encode('fake-avatar-bytes');
        $ktpSample = base64_encode('fake-ktp-bytes');

        $this->postJson('/api/auth/profile', [
            'ktp_number' => '1117021234560001',
            'avatar_base64' => $avatarSample,
            'ktp_photo_base64' => $ktpSample,
            'ktp_file_name' => 'ktp_annisa.jpg',
        ], $headers1)
            ->assertOk()
            ->assertJsonPath('user.ktp_number', '1117 0212 3456 0001')
            ->assertJsonPath('user.avatar_base64', $avatarSample)
            ->assertJsonPath('user.ktp_photo_base64', $ktpSample);

        // Login ulang menerbitkan token baru dan tetap memuat foto profil & data KTP
        $login2 = $this->postJson('/api/auth/firebase-sync', [
            'firebase_id_token' => 'tok-2',
            'auth_provider' => 'email',
        ])->assertOk();

        $login2->assertJsonPath('user.ktp_number', '1117 0212 3456 0001')
            ->assertJsonPath('user.avatar_base64', $avatarSample)
            ->assertJsonPath('user.ktp_photo_base64', $ktpSample)
            ->assertJsonPath('user.ktp_file_name', 'ktp_annisa.jpg');
    }
}
