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

    public function test_cash_withdrawal_creates_pending_token_then_settles_on_confirmation(): void
    {
        $user = $this->createAuthenticatedUser(500000);
        $requestId = (string) Str::uuid();

        $response = $this->actingAs($user, 'sanctum')->postJson('/api/transactions', [
            'type' => 'tarik_tunai',
            'provider' => 'Indomaret',
            'amount' => 200000,
            'quoted_admin_fee' => 5000,
            'request_id' => $requestId,
            'pin' => '123456',
        ]);

        $response->assertStatus(201)
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('transaction.type', 'tarik_tunai')
            ->assertJsonPath('transaction.provider', 'Indomaret')
            ->assertJsonPath('transaction.status', 'pending')
            ->assertJsonPath('transaction.admin_fee', 5000)
            ->assertJsonPath('transaction.total_amount', 205000)
            ->assertJsonPath('wallet.balance', 500000);

        $tx = Transaction::where('user_id', $user->id)->firstOrFail();
        $this->assertStringStartsWith('XM', (string) $tx->target_number);
        $this->assertSame('outlet', $tx->metadata['channel_type']);
        $this->assertSame(60, $tx->metadata['expires_in_minutes']);

        // Idempotent retry must not create a second pending transaction
        $retry = $this->actingAs($user, 'sanctum')->postJson('/api/transactions', [
            'type' => 'tarik_tunai',
            'provider' => 'Indomaret',
            'amount' => 200000,
            'quoted_admin_fee' => 5000,
            'request_id' => $requestId,
            'pin' => '123456',
        ]);

        $retry->assertStatus(200)
            ->assertJsonPath('transaction.id', $tx->id);

        // Confirm withdrawal (third-party / demo confirmation) settles and deducts balance
        $confirm = $this->actingAs($user, 'sanctum')
            ->postJson("/api/transactions/{$tx->id}/confirm-withdrawal");

        $confirm->assertStatus(200)
            ->assertJsonPath('transaction.status', 'success')
            ->assertJsonPath('wallet.balance', 295000);
    }

    public function test_cash_withdrawal_rejects_wrong_pin_and_insufficient_balance(): void
    {
        $user = $this->createAuthenticatedUser(100000);

        $wrongPin = $this->actingAs($user, 'sanctum')->postJson('/api/transactions', [
            'type' => 'tarik_tunai',
            'provider' => 'Bank BSI',
            'amount' => 100000,
            'quoted_admin_fee' => 3000,
            'request_id' => (string) Str::uuid(),
            'pin' => '999999',
        ]);
        $wrongPin->assertStatus(422);

        $insufficient = $this->actingAs($user, 'sanctum')->postJson('/api/transactions', [
            'type' => 'tarik_tunai',
            'provider' => 'Bank BSI',
            'amount' => 100000,
            'quoted_admin_fee' => 3000,
            'request_id' => (string) Str::uuid(),
            'pin' => '123456',
        ]);
        $insufficient->assertStatus(422);
        $this->assertSame(100000, Wallet::where('user_id', $user->id)->firstOrFail()->balance);
    }
}
