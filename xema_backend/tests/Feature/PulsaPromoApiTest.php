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

class PulsaPromoApiTest extends TestCase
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

    private function makeUser(int $balance = 200000): User
    {
        $user = User::factory()->create([
            'firebase_uid' => 'uid-'.Str::random(10),
            'phone' => '085123435656',
            'pin_hash' => Hash::make('123456'),
        ]);
        Wallet::create([
            'user_id' => $user->id,
            'balance' => $balance,
            'xema_points' => 0,
            'gold_grams' => 0,
        ]);

        return $user;
    }

    public function test_first_pulsa_gets_30_percent_and_multiples_of_7_get_20_percent(): void
    {
        $user = $this->makeUser(500000);

        // 1st Pulsa -> 30% discount on Rp 10.000 = Rp 3.000 off -> total Rp 7.500 (with 500 admin)
        $this->actingAs($user, 'sanctum')
            ->getJson('/api/pulsa/promo')
            ->assertStatus(200)
            ->assertJsonPath('discount_percent', 30)
            ->assertJsonPath('next_purchase_number', 1);

        $first = $this->actingAs($user, 'sanctum')
            ->postJson('/api/transactions', [
                'type' => 'pulsa',
                'title' => 'Pulsa 10rb',
                'payment_method' => 'Saldo Xema Wallet',
                'amount' => 10000,
                'admin_fee' => 500,
            ]);
        $first->assertStatus(201)
            ->assertJsonPath('transaction.total_amount', 7500)
            ->assertJsonPath('transaction.metadata.promo_discount_percent', 30)
            ->assertJsonPath('transaction.metadata.promo_discount_amount', 3000);

        // Seed 5 more Pulsa purchases (total = 6) -> next (7th) must get 20% discount
        for ($i = 2; $i <= 6; $i++) {
            Transaction::create([
                'user_id' => $user->id,
                'reference_no' => 'XM-PULSA-SEED-'.$i,
                'type' => 'pulsa',
                'title' => 'Pulsa 10rb',
                'payment_method' => 'Saldo Xema Wallet',
                'amount' => 10000,
                'admin_fee' => 500,
                'total_amount' => 10500,
                'status' => 'success',
            ]);
        }

        $this->actingAs($user, 'sanctum')
            ->getJson('/api/pulsa/promo')
            ->assertStatus(200)
            ->assertJsonPath('discount_percent', 20)
            ->assertJsonPath('next_purchase_number', 7);

        $seventh = $this->actingAs($user, 'sanctum')
            ->postJson('/api/transactions', [
                'type' => 'pulsa',
                'title' => 'Pulsa 10rb',
                'payment_method' => 'Saldo Xema Wallet',
                'amount' => 10000,
                'admin_fee' => 500,
            ]);
        $seventh->assertStatus(201)
            ->assertJsonPath('transaction.total_amount', 8500)
            ->assertJsonPath('transaction.metadata.promo_discount_percent', 20)
            ->assertJsonPath('transaction.metadata.promo_discount_amount', 2000);
    }
}
