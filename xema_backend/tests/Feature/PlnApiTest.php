<?php

namespace Tests\Feature;

use App\Models\PlnCustomer;
use App\Models\PlnTransaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class PlnApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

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
                $table->string('fcm_status')->default('sent');
                $table->timestamps();
            });
        }
        if (! Schema::hasTable('personal_access_tokens')) {
            Schema::create('personal_access_tokens', function (Blueprint $table) {
                $table->id();
                $table->morphs('tokenable');
                $table->string('name');
                $table->string('token', 64)->unique();
                $table->text('abilities')->nullable();
                $table->timestamp('last_used_at')->nullable();
                $table->timestamp('expires_at')->nullable();
                $table->timestamps();
            });
        }
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    public function test_pln_inquiry_rejects_cutoff_hours_and_accepts_normal_hours(): void
    {
        Carbon::setTestNow(Carbon::create(2026, 12, 16, 23, 30, 0, 'Asia/Jakarta'));

        $cutoffResp = $this->postJson('/api/pln/inquiry', [
            'idpel' => '45994543223',
            'tipe_layanan' => 'PRABAYAR',
        ]);
        $cutoffResp->assertStatus(422)
            ->assertJsonPath('code', 'PLN_CUTOFF');

        Carbon::setTestNow(Carbon::create(2026, 12, 16, 10, 0, 0, 'Asia/Jakarta'));

        $okResp = $this->postJson('/api/pln/inquiry', [
            'idpel' => '45994543223',
            'tipe_layanan' => 'PRABAYAR',
        ]);
        $okResp->assertStatus(200)
            ->assertJsonPath('data.idpel', '45994543223')
            ->assertJsonPath('data.tarif_daya', 'R1/900')
            ->assertJsonPath('data.admin_bank', 1500);
        $this->assertStringContainsString('*', (string) $okResp->json('data.nama_pelanggan_masked'));
    }

    public function test_pln_inquiry_validates_digits_lunas_and_arrears_limit(): void
    {
        Carbon::setTestNow(Carbon::create(2026, 12, 16, 10, 0, 0, 'Asia/Jakarta'));

        // Token accepts 11-12 digits, rejects 10 digits or non-numeric
        $this->postJson('/api/pln/inquiry', [
            'idpel' => '1234567890',
            'tipe_layanan' => 'PRABAYAR',
        ])->assertStatus(422)->assertJsonPath('code', 'INVALID_IDPEL');

        // Tagihan requires exactly 12 digits
        $this->postJson('/api/pln/inquiry', [
            'idpel' => '45994543223',
            'tipe_layanan' => 'PASCABAYAR',
        ])->assertStatus(422)->assertJsonPath('code', 'INVALID_IDPEL');

        // Already paid customer
        $this->postJson('/api/pln/inquiry', [
            'idpel' => '512345678902',
            'tipe_layanan' => 'PASCABAYAR',
        ])->assertStatus(422)->assertJsonPath('code', 'ALREADY_PAID');

        // Arrears > 4 sheets rejected
        $this->postJson('/api/pln/inquiry', [
            'idpel' => '512345678903',
            'tipe_layanan' => 'PASCABAYAR',
        ])->assertStatus(422)->assertJsonPath('code', 'ARREARS_LIMIT');

        // Valid Pascabayar customer with 1 sheet
        $validPostpaid = $this->postJson('/api/pln/inquiry', [
            'idpel' => '171880022135',
            'tipe_layanan' => 'PASCABAYAR',
        ]);
        $validPostpaid->assertStatus(200)
            ->assertJsonPath('data.nominal_tagihan', 300000)
            ->assertJsonPath('data.admin_bank', 1500)
            ->assertJsonPath('data.total_bayar', 301500);
    }

    public function test_pln_checkout_and_midtrans_webhook_settlement_generates_20_digit_token(): void
    {
        Carbon::setTestNow(Carbon::create(2026, 12, 16, 14, 0, 0, 'Asia/Jakarta'));
        Http::fake([
            'app.sandbox.midtrans.com/*' => Http::response([
                'token' => 'snap-token-test-123',
                'redirect_url' => 'https://app.sandbox.midtrans.com/snap/v2/vtweb/snap-token-test-123',
            ], 201),
        ]);

        $user = User::factory()->create();
        Wallet::create([
            'user_id' => $user->id,
            'balance' => 1000000,
            'xema_points' => 0,
            'gold_grams' => 0,
        ]);

        $checkout = $this->actingAs($user, 'sanctum')->postJson('/api/pln/checkout', [
            'idpel' => '45994543223',
            'tipe_layanan' => 'PRABAYAR',
            'nominal' => 49000,
        ]);

        $checkout->assertStatus(201)
            ->assertJsonPath('transaction.status', 'PENDING')
            ->assertJsonPath('transaction.admin_bank', 1500)
            ->assertJsonPath('transaction.total_bayar', 50500);

        $orderId = (string) $checkout->json('transaction.order_id');
        $totalBayar = (string) $checkout->json('transaction.total_bayar');

        $serverKey = (string) env('MIDTRANS_SERVER_KEY', '');
        $signature = $serverKey !== ''
            ? hash('sha512', $orderId . '200' . $totalBayar . $serverKey)
            : '';

        $webhook = $this->postJson('/api/midtrans/webhook', [
            'order_id' => $orderId,
            'status_code' => '200',
            'gross_amount' => $totalBayar,
            'transaction_status' => 'settlement',
            'signature_key' => $signature,
        ]);

        $webhook->assertStatus(200)
            ->assertJsonPath('transaction.status', 'SUCCESS');

        $tokenStroom = (string) $webhook->json('transaction.token_stroom');
        $this->assertMatchesRegularExpression('/^\d{4} \d{4} \d{4} \d{4} \d{4}$/', $tokenStroom);

        $this->assertDatabaseHas('pln_transactions', [
            'order_id' => $orderId,
            'status' => 'SUCCESS',
        ]);
    }

    public function test_pln_pascabayar_webhook_marks_customer_lunas(): void
    {
        Carbon::setTestNow(Carbon::create(2026, 12, 16, 14, 0, 0, 'Asia/Jakarta'));
        Http::fake([
            'app.sandbox.midtrans.com/*' => Http::response([
                'token' => 'snap-token-postpaid-1',
                'redirect_url' => 'https://app.sandbox.midtrans.com/snap/v2/vtweb/snap-token-postpaid-1',
            ], 201),
        ]);

        $checkout = $this->postJson('/api/pln/checkout', [
            'idpel' => '171880022135',
            'tipe_layanan' => 'PASCABAYAR',
        ]);

        $checkout->assertStatus(201)
            ->assertJsonPath('transaction.status', 'PENDING')
            ->assertJsonPath('transaction.total_bayar', 301500);

        $orderId = (string) $checkout->json('transaction.order_id');
        $serverKey = (string) env('MIDTRANS_SERVER_KEY', '');
        $signature = $serverKey !== ''
            ? hash('sha512', $orderId . '200301500' . $serverKey)
            : '';

        $this->postJson('/api/midtrans/webhook', [
            'order_id' => $orderId,
            'status_code' => '200',
            'gross_amount' => '301500',
            'transaction_status' => 'settlement',
            'signature_key' => $signature,
        ])->assertStatus(200)->assertJsonPath('transaction.status', 'SUCCESS');

        $this->assertTrue(PlnCustomer::where('idpel', '171880022135')->firstOrFail()->status_lunas);
        $this->assertSame(PlnTransaction::STATUS_SUCCESS, PlnTransaction::where('order_id', $orderId)->firstOrFail()->status);
    }

    public function test_pln_wallet_and_ewallet_payment_methods_apply_dynamic_fees(): void
    {
        Carbon::setTestNow(Carbon::create(2026, 12, 16, 14, 0, 0, 'Asia/Jakarta'));

        $user = User::factory()->create();
        Wallet::create([
            'user_id' => $user->id,
            'balance' => 500000,
            'xema_points' => 0,
            'gold_grams' => 0,
        ]);

        // 1. Saldo Xema Wallet -> Admin 500, immediate SUCCESS, deducts wallet balance
        $walletRes = $this->actingAs($user, 'sanctum')->postJson('/api/pln/checkout', [
            'idpel' => '45994543223',
            'tipe_layanan' => 'PRABAYAR',
            'nominal' => 19000,
            'payment_method' => 'Saldo Xema Wallet',
            'channel' => 'xema',
        ]);

        $walletRes->assertStatus(201)
            ->assertJsonPath('transaction.status', 'SUCCESS')
            ->assertJsonPath('transaction.admin_bank', 500)
            ->assertJsonPath('transaction.total_bayar', 19500);
        $this->assertMatchesRegularExpression('/^\d{4} \d{4} \d{4} \d{4} \d{4}$/', (string) $walletRes->json('transaction.token_stroom'));
        $this->assertSame(480500, Wallet::where('user_id', $user->id)->firstOrFail()->balance);

        // 2. E-Wallet -> Admin 1000, starts PENDING without deducting Xema wallet balance
        $ewalletRes = $this->actingAs($user, 'sanctum')->postJson('/api/pln/checkout', [
            'idpel' => '171880022135',
            'tipe_layanan' => 'PASCABAYAR',
            'payment_method' => 'E-Wallet GoPay',
            'channel' => 'gopay',
        ]);

        $ewalletRes->assertStatus(201)
            ->assertJsonPath('transaction.status', 'PENDING')
            ->assertJsonPath('transaction.admin_bank', 1000)
            ->assertJsonPath('transaction.total_bayar', 301000);
        $this->assertSame(480500, Wallet::where('user_id', $user->id)->firstOrFail()->balance);
    }

    public function test_pln_status_endpoint_falls_back_to_snap_token_when_v2_returns_403(): void
    {
        Carbon::setTestNow(Carbon::create(2026, 12, 16, 14, 0, 0, 'Asia/Jakarta'));
        putenv('MIDTRANS_SERVER_KEY=SB-Mid-server-TestKeyForPhpUnit');
        $_ENV['MIDTRANS_SERVER_KEY'] = 'SB-Mid-server-TestKeyForPhpUnit';

        PlnCustomer::seedDefaultsIfEmpty();
        $plnTx = PlnTransaction::create([
            'order_id' => 'XEMA-PLN-403-FALLBACK',
            'idpel' => '45994543223',
            'tipe_layanan' => PlnCustomer::SERVICE_PRABAYAR,
            'nominal' => 19000,
            'admin_bank' => 1500,
            'total_bayar' => 20500,
            'status' => PlnTransaction::STATUS_PENDING,
            'nomor_referensi' => '99887766552',
            'midtrans_snap_token' => 'pln-snap-tok-403',
            'midtrans_redirect_url' => 'https://app.sandbox.midtrans.com/snap/v4/redirection/pln-snap-tok-403',
        ]);

        Http::fake([
            'https://api.sandbox.midtrans.com/v2/XEMA-PLN-403-FALLBACK/status' => Http::response([
                'error' => 'Access denied',
            ], 403),
            'https://app.sandbox.midtrans.com/snap/v1/transactions/pln-snap-tok-403' => Http::response([
                'error_messages' => ['transaction has been succeed'],
            ], 409),
        ]);

        $response = $this->getJson("/api/pln/transactions/{$plnTx->order_id}/status");

        $response->assertStatus(200)
            ->assertJsonPath('transaction.status', 'SUCCESS');
        $this->assertMatchesRegularExpression('/^\d{4} \d{4} \d{4} \d{4} \d{4}$/', (string) $response->json('transaction.token_stroom'));
    }

    public function test_pln_checkout_creates_payment_link_and_settles_on_payment_link_status(): void
    {
        Carbon::setTestNow(Carbon::create(2026, 12, 16, 14, 0, 0, 'Asia/Jakarta'));
        putenv('MIDTRANS_SERVER_KEY=SB-Mid-server-TestKeyForPhpUnit');
        $_ENV['MIDTRANS_SERVER_KEY'] = 'SB-Mid-server-TestKeyForPhpUnit';

        PlnCustomer::seedDefaultsIfEmpty();

        Http::fake([
            'https://api.sandbox.midtrans.com/v1/payment-links' => Http::response([
                'order_id' => 'XEMA-PLN-LINK-1',
                'payment_url' => 'https://app.sandbox.midtrans.com/payment-links/pln-link-abc',
            ], 200),
            'https://api.sandbox.midtrans.com/v1/payment-links/*' => Http::response([
                'gross_amount' => 51500,
                'last_snap_transaction_status' => 'settlement',
                'purchases' => [
                    ['payment_status' => 'SETTLEMENT'],
                ],
            ], 200),
        ]);

        $checkout = $this->postJson('/api/pln/checkout', [
            'idpel' => '45994543223',
            'tipe_layanan' => 'PRABAYAR',
            'nominal' => 50000,
            'payment_method' => 'Transfer Bank BNI',
            'channel' => 'bni',
        ]);

        $checkout->assertStatus(201)
            ->assertJsonPath('transaction.status', 'PENDING')
            ->assertJsonPath(
                'transaction.midtrans_redirect_url',
                'https://app.sandbox.midtrans.com/payment-links/pln-link-abc'
            );

        $orderId = $checkout->json('transaction.order_id');
        $status = $this->getJson("/api/pln/transactions/{$orderId}/status");

        $status->assertStatus(200)
            ->assertJsonPath('transaction.status', 'SUCCESS');
        $this->assertMatchesRegularExpression('/^\d{4} \d{4} \d{4} \d{4} \d{4}$/', (string) $status->json('transaction.token_stroom'));
    }
}
