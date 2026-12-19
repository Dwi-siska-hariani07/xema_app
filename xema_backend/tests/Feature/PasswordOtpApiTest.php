<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class PasswordOtpApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_send_verify_and_reset_password_via_random_email_otp(): void
    {
        Mail::fake();

        $user = User::factory()->create([
            'email' => 'annisa@example.com',
            'password' => Hash::make('oldpass123'),
        ]);

        $send = $this->postJson('/api/auth/password-otp/send', [
            'email' => 'annisa@example.com',
        ]);
        $send->assertStatus(200)
            ->assertJsonPath('status', 'success');

        $this->assertTrue(Cache::has('xema_pw_otp:annisa@example.com'));

        // Wrong OTP is rejected
        $this->postJson('/api/auth/password-otp/verify', [
            'email' => 'annisa@example.com',
            'otp' => '000000',
        ])->assertStatus(422);

        // Put known 6-digit OTP hash to verify verification & reset flow
        Cache::put('xema_pw_otp:annisa@example.com', Hash::make('482913'), now()->addMinutes(10));

        $this->postJson('/api/auth/password-otp/verify', [
            'email' => 'annisa@example.com',
            'otp' => '482913',
        ])->assertStatus(200)
            ->assertJsonPath('status', 'success');

        $this->postJson('/api/auth/password-otp/reset', [
            'email' => 'annisa@example.com',
            'otp' => '482913',
            'password' => 'newpass456',
        ])->assertStatus(200)
            ->assertJsonPath('status', 'success');

        $this->assertTrue(Hash::check('newpass456', $user->fresh()->password));
        $this->assertFalse(Cache::has('xema_pw_otp:annisa@example.com'));
    }

    public function test_send_and_verify_signup_email_otp(): void
    {
        Mail::fake();

        $this->postJson('/api/auth/signup-otp/send', [
            'email' => 'baru@gmail.com',
        ])->assertStatus(200)
            ->assertJsonPath('status', 'success');

        $this->assertTrue(Cache::has('xema_signup_otp:baru@gmail.com'));

        Cache::put('xema_signup_otp:baru@gmail.com', Hash::make('654321'), now()->addMinutes(10));

        $this->postJson('/api/auth/signup-otp/verify', [
            'email' => 'baru@gmail.com',
            'otp' => '111111',
        ])->assertStatus(422);

        $this->postJson('/api/auth/signup-otp/verify', [
            'email' => 'baru@gmail.com',
            'otp' => '654321',
        ])->assertStatus(200)
            ->assertJsonPath('status', 'success');

        $this->assertFalse(Cache::has('xema_signup_otp:baru@gmail.com'));
    }
}
