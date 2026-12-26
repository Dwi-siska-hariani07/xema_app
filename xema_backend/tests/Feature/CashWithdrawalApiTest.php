<?php

namespace Tests\Feature;

use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;
use Tests\TestCase;

class CashWithdrawalApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        Schema::table('users', function (Blueprint $table) {
            if (! Schema::hasColumn('users', 'firebase_uid')) {
                $table->string('firebase_uid')->nullable();
            }
            if (! Schema::hasColumn('users', 'phone')) {
                $table->string('phone')->nullable();
            }
            if (! Schema::hasColumn('users', 'pin_hash')) {
                $table->string('pin_hash')->nullable();
            }
        });

        if (! Schema::hasTable('wallets')) {
            Schema::create('wallets', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id');
                $table->unsignedBigInteger('balance')->default(0);
                $table->unsignedInteger('xema_points')->default(0);
                $table->decimal('gold_grams', 10, 4)->default(0);
                $table->timestamps();
            });
        }
        if (! Schema::hasTable('transactions')) {
            Schema::create('transactions', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id');
                $table->string('reference_no')->unique();
                $table->string('type');
                $table->string('title');
                $table->string('target_number')->nullable();
                $table->string('provider')->nullable();
                $table->string('payment_method');
                $table->unsignedBigInteger('amount');
                $table->unsignedBigInteger('admin_fee')->default(0);
                $table->unsignedBigInteger('total_amount');
                $table->string('status')->default('success');
                $table->string('payment_gateway_url', 512)->nullable();
                $table->json('metadata')->nullable();
                $table->timestamps();
            });
        }
        if (! Schema::hasTable('push_notifications')) {
            Schema::create('push_notifications', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id')->nullable();
                $table->string('title');
                $table->text('body');
                $table->string('type')->default('transaction');
                $table->boolean('is_read')->default(false);
                $table->string('fcm_status')->default('simulated');
                $table->timestamps();
            });
        }
    }

    private function createAuthenticatedUser(int $balance = 1000000): User
    {
        $user = User::factory()->create([
            'firebase_uid' => 'uid-'.Str::random(10),
            'phone' => '085123435656',
            'pin_hash' => Hash::make('123456'),
        ]);

        Wallet::create([
            'user_id' => $user->id,
            'balance' => $balance,
            'xema_points' => 2500,
            'gold_grams' => 0,
        ]);

        return $user;
    }

    public function test_cash_withdrawal_creates_pending_token_then_settles_with_20x_free_quota(): void
    {
        $user = $this->createAuthenticatedUser(500000);
        $requestId = (string) Str::uuid();

        $rules = $this->actingAs($user, 'sanctum')->getJson('/api/tarik-tunai/rules');
        $rules->assertStatus(200)
            ->assertJsonPath('free_quota_limit', 20)
            ->assertJsonPath('remaining_free_quota', 20)
            ->assertJsonPath('current_admin_fee', 0);

        $response = $this->actingAs($user, 'sanctum')->postJson('/api/transactions', [
            'type' => 'tarik_tunai',
            'provider' => 'Indomaret',
            'amount' => 150000,
            'quoted_admin_fee' => 0,
            'request_id' => $requestId,
            'pin' => '123456',
        ]);

        $response->assertStatus(201)
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('transaction.type', 'tarik_tunai')
            ->assertJsonPath('transaction.provider', 'Indomaret')
            ->assertJsonPath('transaction.status', 'pending')
            ->assertJsonPath('transaction.admin_fee', 0)
            ->assertJsonPath('transaction.total_amount', 150000)
            ->assertJsonPath('wallet.balance', 500000);

        $tx = Transaction::where('user_id', $user->id)->firstOrFail();
        $this->assertLessThanOrEqual(14, strlen($tx->reference_no));
        $this->assertStringStartsWith('XM', (string) $tx->target_number);

        $confirm = $this->actingAs($user, 'sanctum')
            ->postJson("/api/transactions/{$tx->id}/confirm-withdrawal");

        $confirm->assertStatus(200)
            ->assertJsonPath('transaction.status', 'success')
            ->assertJsonPath('wallet.balance', 350000);
    }

    public function test_cash_withdrawal_charges_4000_after_20_withdrawals_and_validates_channels(): void
    {
        $user = $this->createAuthenticatedUser(500000);

        for ($i = 0; $i < 20; $i++) {
            Transaction::create([
                'user_id' => $user->id,
                'reference_no' => 'XM-TT-SEED'.$i,
                'type' => 'tarik_tunai',
                'title' => 'Tarik Tunai ATM BCA',
                'target_number' => '123456',
                'provider' => 'ATM BCA',
                'payment_method' => 'Saldo Xema Wallet',
                'amount' => 100000,
                'admin_fee' => 0,
                'total_amount' => 100000,
                'status' => 'success',
            ]);
        }

        $rules = $this->actingAs($user, 'sanctum')->getJson('/api/tarik-tunai/rules');
        $rules->assertStatus(200)
            ->assertJsonPath('remaining_free_quota', 0)
            ->assertJsonPath('current_admin_fee', 4000);

        // ATM BCA rejects 50.000 (must be 100k-600k)
        $badAtmAmount = $this->actingAs($user, 'sanctum')->postJson('/api/transactions', [
            'type' => 'tarik_tunai',
            'provider' => 'ATM BCA',
            'amount' => 50000,
            'quoted_admin_fee' => 4000,
            'request_id' => (string) Str::uuid(),
            'pin' => '123456',
        ]);
        $badAtmAmount->assertStatus(422);

        $atmOk = $this->actingAs($user, 'sanctum')->postJson('/api/transactions', [
            'type' => 'tarik_tunai',
            'provider' => 'ATM BCA',
            'amount' => 200000,
            'quoted_admin_fee' => 4000,
            'request_id' => (string) Str::uuid(),
            'pin' => '123456',
        ]);
        $atmOk->assertStatus(201)
            ->assertJsonPath('transaction.admin_fee', 4000)
            ->assertJsonPath('transaction.total_amount', 204000);
    }

    public function test_expired_cash_withdrawal_token_automatically_fails_without_deducting_wallet(): void
    {
        $user = $this->createAuthenticatedUser(500000);

        $tx = Transaction::create([
            'user_id' => $user->id,
            'reference_no' => 'XM-TT-EXP01',
            'type' => 'tarik_tunai',
            'title' => 'Tarik Tunai ATM BCA',
            'target_number' => '654321',
            'provider' => 'ATM BCA',
            'payment_method' => 'Saldo Xema Wallet',
            'amount' => 200000,
            'admin_fee' => 0,
            'total_amount' => 200000,
            'status' => 'pending',
            'metadata' => [
                'withdrawal_code' => '654321',
                'channel_type' => 'atm',
                'expires_at' => now()->subMinute()->toIso8601String(),
                'expires_in_minutes' => 15,
            ],
        ]);

        $statusResponse = $this->actingAs($user, 'sanctum')
            ->getJson("/api/transactions/{$tx->id}/status");

        $statusResponse->assertStatus(200)
            ->assertJsonPath('transaction.status', 'failed')
            ->assertJsonPath('transaction.metadata.expired', true)
            ->assertJsonPath('wallet.balance', 500000);

        $confirmExpired = $this->actingAs($user, 'sanctum')
            ->postJson("/api/transactions/{$tx->id}/confirm-withdrawal");

        $confirmExpired->assertStatus(422)
            ->assertJsonPath('transaction.status', 'failed');
    }
}
