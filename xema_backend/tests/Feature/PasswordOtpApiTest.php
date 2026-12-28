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

    public function test_send_password_otp_by_phone_resolves_registered_email(): void
    {
        Mail::fake();

        User::factory()->create([
            'email' => 'annisaliandes02@gmail.com',
            'phone' => '085123435656',
            'password' => Hash::make('oldpass123'),
        ]);

        // Unregistered phone fails with 422
        $this->postJson('/api/auth/password-otp/send', [
            'phone' => '081111111111',
        ])->assertStatus(422)
            ->assertJsonPath('status', 'error');

        // Registered phone (even with spaces/+62) resolves user email and sends OTP
        $send = $this->postJson('/api/auth/password-otp/send', [
            'phone' => '0851 2343 5656',
        ]);

        $send->assertStatus(200)
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('email', 'annisaliandes02@gmail.com')
            ->assertJsonPath('masked_email', 'an***@gmail.com');

        $this->assertTrue(Cache::has('xema_pw_otp:annisaliandes02@gmail.com'));
    }

    public function test_signup_otp_rejects_duplicate_email_or_phone(): void
    {
        Mail::fake();

        User::factory()->create([
            'email' => 'terdaftar@gmail.com',
            'phone' => '085178026366',
        ]);

        // Duplicate email only
        $this->postJson('/api/auth/signup-otp/send', [
            'email' => 'terdaftar@gmail.com',
            'phone' => '081234567899',
        ])->assertStatus(422)
            ->assertJsonPath('already_registered', true)
            ->assertJsonPath('email_registered', true)
            ->assertJsonPath('phone_registered', false);

        // Duplicate phone only (with +62 formatting and new email)
        $this->postJson('/api/auth/signup-otp/send', [
            'email' => 'emailbaru@gmail.com',
            'phone' => '+62 851-7802-6366',
        ])->assertStatus(422)
            ->assertJsonPath('already_registered', true)
            ->assertJsonPath('email_registered', false)
            ->assertJsonPath('phone_registered', true);

        // Both duplicate
        $this->postJson('/api/auth/signup-otp/send', [
            'email' => 'terdaftar@gmail.com',
            'phone' => '085178026366',
        ])->assertStatus(422)
            ->assertJsonPath('already_registered', true)
            ->assertJsonPath('email_registered', true)
            ->assertJsonPath('phone_registered', true);
    }
}
