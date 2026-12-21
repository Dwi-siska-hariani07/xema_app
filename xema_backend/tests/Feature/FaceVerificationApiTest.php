<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class FaceVerificationApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_face_verification_succeeds_with_valid_password_otp_session(): void
    {
        $user = User::factory()->create([
            'email' => 'annisa@example.com',
            'face_verified_at' => null,
        ]);

        Cache::put('xema_pw_otp:annisa@example.com', Hash::make('482913'), now()->addMinutes(10));

        $response = $this->postJson('/api/auth/face-verification', [
            'email' => 'annisa@example.com',
            'otp' => '482913',
            'method' => 'blink',
        ]);

        $response->assertStatus(200)
            ->assertJsonPath('status', 'success');

        $this->assertNotNull($user->fresh()->face_verified_at);
        $this->assertSame('blink', Cache::get('xema_pw_face_verified:annisa@example.com'));
    }

    public function test_face_verification_rejects_invalid_otp_for_password_reset(): void
    {
        $user = User::factory()->create([
            'email' => 'annisa@example.com',
            'face_verified_at' => null,
        ]);

        Cache::put('xema_pw_otp:annisa@example.com', Hash::make('482913'), now()->addMinutes(10));

        $this->postJson('/api/auth/face-verification', [
            'email' => 'annisa@example.com',
            'otp' => '000000',
            'method' => 'blink',
        ])->assertStatus(422)
            ->assertJsonPath('status', 'error');

        $this->assertNull($user->fresh()->face_verified_at);
    }

    public function test_authenticated_user_can_record_face_verification(): void
    {
        $user = User::factory()->create([
            'email' => 'lisa@example.com',
            'face_verified_at' => null,
        ]);

        $this->actingAs($user, 'sanctum')
            ->postJson('/api/auth/face-verification', [
                'method' => 'demo',
            ])
            ->assertStatus(200)
            ->assertJsonPath('status', 'success');

        $this->assertNotNull($user->fresh()->face_verified_at);
    }
}
