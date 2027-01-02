<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\Wallet;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class GoldApiTest extends TestCase
{
    use RefreshDatabase;

    private function loginWithWallet(int $balance, float $grams = 0): void
    {
        $user = User::factory()->create(['pin_hash' => Hash::make('012345')]);
        Wallet::create(['user_id' => $user->id, 'balance' => $balance, 'gold_grams' => $grams]);
        $this->actingAs($user, 'sanctum');
    }

    private function trade(string $side, int $amount, string $id, string $pin = '012345')
    {
        return $this->postJson('/api/gold/'.$side, [
            'amount' => $amount, 'request_id' => $id, 'pin' => $pin,
        ]);
    }

    public function test_auth_and_pin_block(): void
    {
        $this->getJson('/api/gold/summary')->assertUnauthorized();
        $this->loginWithWallet(100000);
        foreach ([422, 422, 429] as $status) {
            $this->trade('buy', 50000, 'test', '111111')->assertStatus($status);
        }
        $this->trade('buy', 50000, 'test')->assertStatus(429);
        $this->assertDatabaseCount('gold_trades', 0);
        $this->assertDatabaseHas('wallets', ['balance' => 100000]);
    }

    public function test_portfolio_and_replay(): void
    {
        $this->loginWithWallet(2300000);
        $this->trade('buy', 1, 'small')->assertUnprocessable();
        $this->trade('buy', 2300000, 'buy')->assertCreated()->assertJsonPath('balance', 0);
        $this->trade('buy', 2300000, 'buy')->assertOk();
        $this->trade('buy', 50000, 'buy')->assertConflict();
        $this->trade('buy', 50000, 'over')->assertUnprocessable();
        $this->trade('sell', 99999, 'small')->assertUnprocessable();
        $this->trade('sell', 112500, 'sell')->assertCreated()->assertJsonPath('cost', 2185000);
        $this->trade('sell', 2250000, 'over')->assertUnprocessable();
        $this->trade('sell', 2137500, 'all')->assertCreated()->assertJsonPath('cost', 0);
        $this->getJson('/api/gold/summary')->assertJson(['gold_grams' => 0, 'balance' => 2250000]);
        $this->assertDatabaseCount('transactions', 3);
        $this->assertDatabaseCount('gold_trades', 3);
    }

    public function test_daily_limits_and_tax(): void
    {
        $this->loginWithWallet(600000000);
        $this->trade('buy', 230000000, 'a')->assertCreated();
        $this->trade('buy', 345000000, 'b')->assertCreated()->assertJsonPath('buy_left', 0);
        $this->trade('buy', 50000, 'c')->assertUnprocessable();
        $this->trade('sell', 10000000, 'd')->assertCreated()->assertJsonPath('trade.tax', 0);
        $this->trade('sell', 20000000, 'e')->assertCreated()->assertJsonPath('trade.tax', 50000)
            ->assertJsonPath('balance', 54950000);
        $this->trade('sell', 200000000, 'f')->assertUnprocessable();
        $this->travel(1)->day();
        $this->trade('sell', 225000000, 'g')->assertCreated()->assertJsonPath('sell_left', 0);
        $this->trade('sell', 112500, 'h')->assertUnprocessable();
        $this->trade('buy', 50000, 'i')->assertCreated();
    }

    public function test_legacy_holdings_and_generic_endpoint(): void
    {
        $this->loginWithWallet(0, 1);
        $this->getJson('/api/gold/summary')->assertOk()->assertJsonPath('cost', null);
        $this->postJson('/api/transactions', [
            'type' => 'jual_emas', 'payment_method' => 'Saldo Xema', 'title' => 'Jual', 'amount' => 50000,
        ])->assertJsonValidationErrors('type');
        $this->assertDatabaseHas('wallets', ['balance' => 0, 'gold_grams' => 1]);
    }

    public function test_gram_sale_recalculates_quote_and_records_payout_once_across_history_inbox_and_admin(): void
    {
        $this->loginWithWallet(1000, 6);
        $quote = $this->postJson('/api/gold/sell/quote', ['units' => 50001])
            ->assertOk()
            ->assertJsonPath('quote.amount', 11250225)
            ->assertJsonPath('quote.tax', 28126)
            ->assertJsonPath('quote.total_amount', 11222099)
            ->json('quote');
        $this->assertDatabaseCount('gold_trades', 0);

        $payload = [
            'units' => $quote['units'],
            'expected_price' => $quote['price'],
            'expected_total' => $quote['total_amount'],
            'request_id' => 'gram-sale',
            'pin' => '012345',
        ];
        $this->postJson('/api/gold/sell', [...$payload, 'pin' => '111111'])->assertUnprocessable();
        $this->postJson('/api/gold/sell', [...$payload, 'expected_price' => 1])->assertConflict();
        $this->postJson('/api/gold/sell', [...$payload, 'expected_total' => 1])->assertConflict();
        $this->assertDatabaseCount('transactions', 0);
        $this->assertDatabaseCount('push_notifications', 0);

        $receipt = $this->postJson('/api/gold/sell', $payload)
            ->assertCreated()
            ->assertJsonPath('balance', 11223099)
            ->assertJsonPath('gold_grams', 0.9999)
            ->assertJsonPath('trade.status', 'success')
            ->json('trade');
        $this->postJson('/api/gold/sell', $payload)
            ->assertOk()
            ->assertJsonPath('trade.reference_no', $receipt['reference_no']);
        $this->postJson('/api/gold/sell', [...$payload, 'units' => 50002])->assertConflict();
        $this->assertDatabaseCount('gold_trades', 1);
        $this->assertDatabaseCount('transactions', 1);
        $this->assertDatabaseCount('push_notifications', 1);
        $this->assertDatabaseHas('gold_trades', [
            'reference_no' => $receipt['reference_no'],
            'units' => 50001,
            'price' => 2250000,
            'admin_fee' => 0,
            'tax' => 28126,
            'total_amount' => 11222099,
            'status' => 'success',
            'executed_at' => $receipt['executed_at'],
        ]);
        $this->getJson('/api/transactions')->assertOk()->assertSee($receipt['reference_no']);
        $this->getJson('/api/notifications')->assertOk()->assertSee('Penjualan emas berhasil');

        $admin = User::factory()->create(['role' => 'admin']);
        $this->actingAs($admin, 'web')->get('/admin')
            ->assertOk()
            ->assertSee($receipt['reference_no'])
            ->assertSee('5,0001 gram')
            ->assertSee('Rp 11.222.099');
        $this->get('/admin/transactions?type=jual_emas')
            ->assertOk()
            ->assertSee($receipt['reference_no'])
            ->assertSee('5,0001 gram');
    }

    public function test_sell_quotes_and_submission_enforce_exact_gram_limits(): void
    {
        $this->postJson('/api/gold/sell/quote', ['units' => 500])->assertUnauthorized();
        $this->loginWithWallet(0, 101);
        $this->postJson('/api/gold/sell/quote', ['units' => 444])->assertUnprocessable();
        $this->postJson('/api/gold/sell/quote', ['units' => 1000001])->assertUnprocessable();
        $quote = $this->postJson('/api/gold/sell/quote', ['units' => 1000000])->assertOk()->json('quote');
        $this->postJson('/api/gold/sell', [
            'units' => $quote['units'],
            'expected_price' => $quote['price'],
            'expected_total' => $quote['total_amount'],
            'request_id' => 'hundred-grams',
            'pin' => '012345',
        ])->assertCreated()->assertJsonPath('sell_left', 0);
        $this->postJson('/api/gold/sell/quote', ['units' => 500])->assertUnprocessable();
        $this->travel(1)->day();
        $this->postJson('/api/gold/sell/quote', ['units' => 10001])->assertUnprocessable();
        $this->postJson('/api/gold/sell/quote', ['units' => 10000])->assertOk();
    }

    public function test_exact_rupiah_sale_minimum_and_replay(): void
    {
        $this->loginWithWallet(1000, 0.0868);
        $this->getJson('/api/gold/summary')->assertOk()->assertJsonPath('minimum_sell_amount', 100000);
        $this->postJson('/api/gold/sell/quote', ['amount' => 99999])->assertUnprocessable();
        $this->postJson('/api/gold/sell/quote', ['amount' => 300000])->assertUnprocessable();
        $quote = $this->postJson('/api/gold/sell/quote', ['amount' => 100000])
            ->assertOk()->assertJsonPath('quote.units', 445)
            ->assertJsonPath('quote.amount', 100000)->assertJsonPath('quote.total_amount', 100000)->json('quote');
        $payload = [
            'amount' => 100000, 'expected_price' => $quote['price'],
            'expected_total' => $quote['total_amount'], 'request_id' => 'exact-rupiah', 'pin' => '012345',
        ];
        $this->postJson('/api/gold/sell', [...$payload, 'expected_total' => 99999])->assertConflict();
        $this->postJson('/api/gold/sell', [...$payload, 'expected_price' => 1])->assertConflict();
        $this->postJson('/api/gold/sell', [...$payload, 'amount' => 99999, 'expected_total' => 99999])->assertUnprocessable();
        $this->assertDatabaseCount('gold_trades', 0);
        $this->assertDatabaseHas('wallets', ['balance' => 1000, 'gold_grams' => 0.0868]);
        $receipt = $this->postJson('/api/gold/sell', $payload)->assertCreated()
            ->assertJsonPath('trade.amount', 100000)->assertJsonPath('trade.units', 445)
            ->assertJsonPath('gold_grams', 0.0423)->assertJsonPath('balance', 101000)->json('trade');
        $this->postJson('/api/gold/sell', $payload)->assertOk()->assertJsonPath('trade.reference_no', $receipt['reference_no']);
        $this->assertDatabaseCount('gold_trades', 1);
        $this->assertDatabaseCount('transactions', 1);
        $this->assertDatabaseHas('wallets', ['balance' => 101000, 'gold_grams' => 0.0423]);
        $this->postJson('/api/gold/sell/quote', ['amount' => 100000])->assertUnprocessable();
    }

    public function test_gold_buy_and_sell_create_in_app_notifications(): void
    {
        $this->loginWithWallet(2300000);
        $this->trade('buy', 500000, 'buy-notif')->assertCreated();
        $this->assertDatabaseHas('push_notifications', [
            'title' => 'Pembelian emas berhasil',
            'type' => 'transaction',
        ]);

        $this->trade('sell', 225000, 'sell-notif')->assertCreated();
        $this->assertDatabaseHas('push_notifications', [
            'title' => 'Penjualan emas berhasil',
            'type' => 'transaction',
        ]);
    }

}
