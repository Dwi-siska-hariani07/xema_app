<?php

namespace Tests\Feature;

use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class XemaPointsRedeemApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        Schema::table('users', function (Blueprint $table) {
            if (! Schema::hasColumn('users', 'firebase_uid')) {
                $table->string('firebase_uid')->nullable();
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
                $table->string('fcm_status')->nullable();
                $table->timestamps();
            });
        }
    }

    private function makeCompletedUser(int $balance, int $points): User
    {
        $user = User::factory()->create([
            'firebase_uid' => 'uid-'.uniqid(),
            'pin_hash' => bcrypt('123456'),
            'email_verified_at' => now(),
        ]);

        Wallet::create([
            'user_id' => $user->id,
            'balance' => $balance,
            'xema_points' => $points,
            'gold_grams' => 0,
        ]);

        return $user;
    }

    public function test_redeem_points_deducts_points_credits_balance_and_creates_notification(): void
    {
        $user = $this->makeCompletedUser(balance: 50000, points: 120000);

        $response = $this->actingAs($user, 'sanctum')
            ->postJson('/api/wallet/redeem-points', ['points_cost' => 100000]);

        $response->assertCreated()
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('wallet.xema_points', 20000)
            ->assertJsonPath('wallet.balance', 60000)
            ->assertJsonPath('transaction.type', 'redeem_points')
            ->assertJsonPath('transaction.total_amount', 10000);

        $this->assertDatabaseHas('wallets', [
            'user_id' => $user->id,
            'xema_points' => 20000,
            'balance' => 60000,
        ]);

        $this->assertDatabaseHas('transactions', [
            'user_id' => $user->id,
            'type' => 'redeem_points',
            'payment_method' => 'Xema Poin',
            'total_amount' => 10000,
            'status' => 'success',
        ]);

        $this->assertDatabaseHas('push_notifications', [
            'user_id' => $user->id,
            'title' => 'Penukaran Xema Poin Berhasil',
            'type' => 'transaction',
        ]);
    }

    public function test_redeem_points_fails_when_points_insufficient(): void
    {
        $user = $this->makeCompletedUser(balance: 50000, points: 2500);

        $response = $this->actingAs($user, 'sanctum')
            ->postJson('/api/wallet/redeem-points', ['points_cost' => 100000]);

        $response->assertStatus(422)
            ->assertJsonPath('status', 'error');

        $this->assertDatabaseHas('wallets', [
            'user_id' => $user->id,
            'xema_points' => 2500,
            'balance' => 50000,
        ]);
        $this->assertSame(0, Transaction::where('user_id', $user->id)->count());
    }

    public function test_redeem_points_rejects_invalid_tier_and_blocks_spoofed_topup(): void
    {
        $user = $this->makeCompletedUser(balance: 50000, points: 2500);

        $this->actingAs($user, 'sanctum')
            ->postJson('/api/wallet/redeem-points', ['points_cost' => 999])
            ->assertStatus(422);

        $this->actingAs($user, 'sanctum')
            ->postJson('/api/transactions', [
                'type' => 'topup',
                'title' => 'Spoof',
                'payment_method' => 'Xema Poin',
                'amount' => 100000,
            ])
            ->assertStatus(422);
    }

    public function test_points_are_awarded_only_for_pulsa_and_kuota_by_tier(): void
    {
        $user = $this->makeCompletedUser(balance: 500000, points: 0);

        $this->actingAs($user, 'sanctum')
            ->postJson('/api/transactions', [
                'type' => 'pulsa',
                'title' => 'Pulsa 10rb',
                'payment_method' => 'Saldo Xema Wallet',
                'amount' => 10000,
            ])
            ->assertStatus(201)
            ->assertJsonPath('wallet.xema_points', 1000);

        $this->assertDatabaseHas('push_notifications', [
            'user_id' => $user->id,
            'title' => 'Transaksi Xema Berhasil',
            'body' => 'Pulsa 10rb senilai Rp 7.000 berhasil diproses. Selamat, kamu mendapat +1.000 Xema Poin!',
        ]);

        $this->actingAs($user, 'sanctum')
            ->postJson('/api/transactions', [
                'type' => 'kuota',
                'title' => 'Kuota 50rb',
                'payment_method' => 'Saldo Xema Wallet',
                'amount' => 50000,
            ])
            ->assertStatus(201)
            ->assertJsonPath('wallet.xema_points', 6000);

        // E-Wallet / non-pulsa-kuota must award 0 points
        $this->actingAs($user, 'sanctum')
            ->postJson('/api/transactions', [
                'type' => 'ewallet',
                'title' => 'Top Up DANA',
                'payment_method' => 'Saldo Xema Wallet',
                'amount' => 20000,
            ])
            ->assertStatus(201)
            ->assertJsonPath('wallet.xema_points', 6000);
    }
}
