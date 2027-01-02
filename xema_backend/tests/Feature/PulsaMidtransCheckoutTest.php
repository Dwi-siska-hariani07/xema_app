<?php

namespace Tests\Feature;

use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request as HttpClientRequest;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;
use Tests\TestCase;

class PulsaMidtransCheckoutTest extends TestCase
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

    private function makeUser(): User
    {
        $user = User::factory()->create([
            'firebase_uid' => 'uid-'.Str::random(10),
            'phone' => '082273013438',
            'pin_hash' => Hash::make('123456'),
        ]);
        Wallet::create([
            'user_id' => $user->id,
            'balance' => 100000,
            'xema_points' => 0,
            'gold_grams' => 0,
        ]);

        return $user;
    }

    public function test_pulsa_midtrans_snap_checkout_skips_core_va_and_returns_snap_redirect_url(): void
    {
        putenv('MIDTRANS_SERVER_KEY=SB-Mid-server-TestKeyForPhpUnit');
        $_ENV['MIDTRANS_SERVER_KEY'] = 'SB-Mid-server-TestKeyForPhpUnit';

        Http::fake([
            'https://api.sandbox.midtrans.com/v1/payment-links' => Http::response([
                'status_message' => 'Access denied',
            ], 403),
            'https://app.sandbox.midtrans.com/snap/v1/transactions' => Http::response([
                'token' => 'snap-token-pulsa-123',
                'redirect_url' => 'https://app.sandbox.midtrans.com/snap/v4/redirection/snap-token-pulsa-123',
            ], 201),
        ]);

        $user = $this->makeUser();

        $response = $this->actingAs($user, 'sanctum')
            ->postJson('/api/transactions', [
                'type' => 'pulsa',
                'title' => '10.000 (Transfer Bank BCA)',
                'target_number' => '082273013438',
                'provider' => 'Telkomsel',
                'payment_method' => 'Transfer Bank BCA',
                'amount' => 10000,
                'admin_fee' => 1500,
                'metadata' => [
                    'channel' => 'bca',
                    'await_payment' => true,
                    'payment_flow' => 'midtrans_snap',
                ],
            ]);

        $response->assertStatus(201)
            ->assertJsonPath('transaction.status', 'pending')
            ->assertJsonPath('transaction.total_amount', 8500) // 10.000 - 30% promo (3.000) + 1.500 admin
            ->assertJsonPath(
                'transaction.payment_gateway_url',
                'https://app.sandbox.midtrans.com/snap/v4/redirection/snap-token-pulsa-123'
            )
            ->assertJsonPath('transaction.metadata.gateway', 'midtrans_snap_sandbox');

        Http::assertNotSent(fn (HttpClientRequest $req) => str_contains($req->url(), '/v2/charge'));
        Http::assertSent(function (HttpClientRequest $req) {
            return str_contains($req->url(), '/snap/v1/transactions')
                && ($req['transaction_details']['gross_amount'] ?? null) === 8500
                && ($req['customer_details']['phone'] ?? null) === '082273013438'
                && ($req['callbacks']['finish'] ?? null) === 'https://xema.local/payment/finish';
        });
    }

    public function test_pulsa_status_polling_settles_transaction_and_awards_xema_points_on_settlement(): void
    {
        putenv('MIDTRANS_SERVER_KEY=SB-Mid-server-TestKeyForPhpUnit');
        $_ENV['MIDTRANS_SERVER_KEY'] = 'SB-Mid-server-TestKeyForPhpUnit';

        $user = $this->makeUser();
        $tx = Transaction::create([
            'user_id' => $user->id,
            'reference_no' => 'XM-PULSA-TEST-001',
            'type' => 'pulsa',
            'title' => '10.000 (E-Wallet GoPay)',
            'target_number' => '082273013438',
            'provider' => 'Telkomsel',
            'payment_method' => 'E-Wallet GoPay',
            'amount' => 10000,
            'admin_fee' => 1000,
            'total_amount' => 8000,
            'status' => 'pending',
            'payment_gateway_url' => 'https://app.sandbox.midtrans.com/snap/v4/redirection/test-001',
            'metadata' => ['channel' => 'gopay', 'payment_flow' => 'midtrans_snap'],
        ]);

        Http::fake([
            'https://api.sandbox.midtrans.com/v2/XM-PULSA-TEST-001/status' => Http::response([
                'status_code' => '200',
                'order_id' => 'XM-PULSA-TEST-001',
                'transaction_status' => 'settlement',
                'fraud_status' => 'accept',
            ], 200),
        ]);

        $response = $this->actingAs($user, 'sanctum')
            ->getJson("/api/transactions/{$tx->id}/status");

        $response->assertStatus(200)
            ->assertJsonPath('transaction.status', 'success')
            ->assertJsonPath('wallet.xema_points', 1000);
    }

    public function test_pulsa_status_polling_falls_back_to_snap_token_when_v2_status_returns_403(): void
    {
        putenv('MIDTRANS_SERVER_KEY=SB-Mid-server-TestKeyForPhpUnit');
        $_ENV['MIDTRANS_SERVER_KEY'] = 'SB-Mid-server-TestKeyForPhpUnit';

        $user = $this->makeUser();
        $tx = Transaction::create([
            'user_id' => $user->id,
            'reference_no' => 'XM-PULSA-TEST-403',
            'type' => 'pulsa',
            'title' => '10.000 (Transfer Bank BSI)',
            'target_number' => '082273013438',
            'provider' => 'Telkomsel',
            'payment_method' => 'Transfer Bank BSI',
            'amount' => 10000,
            'admin_fee' => 1500,
            'total_amount' => 11500,
            'status' => 'pending',
            'payment_gateway_url' => 'https://app.sandbox.midtrans.com/snap/v4/redirection/snap-tok-403',
            'metadata' => ['channel' => 'bsi', 'payment_flow' => 'midtrans_snap'],
        ]);

        Http::fake([
            'https://api.sandbox.midtrans.com/v2/XM-PULSA-TEST-403/status' => Http::response([
                'error' => 'Access denied',
            ], 403),
            'https://app.sandbox.midtrans.com/snap/v1/transactions/snap-tok-403' => Http::response([
                'error_messages' => ['transaction has been succeed'],
            ], 409),
        ]);

        $response = $this->actingAs($user, 'sanctum')
            ->getJson("/api/transactions/{$tx->id}/status");

        $response->assertStatus(200)
            ->assertJsonPath('transaction.status', 'success')
            ->assertJsonPath('wallet.xema_points', 1000);
    }

    public function test_topup_midtrans_check_falls_back_to_snap_token_when_v2_returns_403(): void
    {
        putenv('MIDTRANS_SERVER_KEY=SB-Mid-server-TestKeyForPhpUnit');
        $_ENV['MIDTRANS_SERVER_KEY'] = 'SB-Mid-server-TestKeyForPhpUnit';

        $user = $this->makeUser();
        $tx = Transaction::create([
            'user_id' => $user->id,
            'reference_no' => 'XM-TOPUP-TEST-403',
            'type' => 'topup',
            'title' => 'Isi Saldo Midtrans',
            'payment_method' => 'Midtrans Sandbox Gateway',
            'amount' => 100000,
            'admin_fee' => 0,
            'total_amount' => 100000,
            'status' => 'pending',
            'payment_gateway_url' => 'https://app.sandbox.midtrans.com/snap/v4/redirection/topup-tok-403',
        ]);

        Http::fake([
            'https://api.sandbox.midtrans.com/v2/XM-TOPUP-TEST-403/status' => Http::response([
                'error' => 'Access denied',
            ], 403),
            'https://app.sandbox.midtrans.com/snap/v1/transactions/topup-tok-403' => Http::response([
                'error_messages' => ['transaction has been succeed'],
            ], 409),
        ]);

        $response = $this->actingAs($user, 'sanctum')
            ->postJson('/api/topups/midtrans/check', [
                'reference' => $tx->reference_no,
            ]);

        $response->assertStatus(200)
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('transaction.status', 'success')
            ->assertJsonPath('wallet.balance', 200000);
    }

    public function test_game_midtrans_snap_checkout_returns_snap_url_and_settles(): void
    {
        putenv('MIDTRANS_SERVER_KEY=SB-Mid-server-TestKeyForPhpUnit');
        $_ENV['MIDTRANS_SERVER_KEY'] = 'SB-Mid-server-TestKeyForPhpUnit';

        Http::fake([
            'https://api.sandbox.midtrans.com/v1/payment-links' => Http::response([
                'status_message' => 'Access denied',
            ], 403),
            'https://app.sandbox.midtrans.com/snap/v1/transactions' => Http::response([
                'token' => 'snap-token-game-123',
                'redirect_url' => 'https://app.sandbox.midtrans.com/snap/v4/redirection/snap-token-game-123',
            ], 201),
        ]);

        $user = $this->makeUser();

        $response = $this->actingAs($user, 'sanctum')
            ->postJson('/api/transactions', [
                'type' => 'game',
                'title' => 'Mobile Legends 70 Diamonds (Transfer Bank BCA)',
                'target_number' => '490061864 (2489)',
                'provider' => 'Mobile Legends: Bang Bang',
                'payment_method' => 'Transfer Bank BCA',
                'amount' => 33000,
                'admin_fee' => 1500,
                'metadata' => [
                    'channel' => 'bca',
                    'await_payment' => true,
                    'payment_flow' => 'midtrans_snap',
                ],
            ]);

        $response->assertStatus(201)
            ->assertJsonPath('transaction.status', 'pending')
            ->assertJsonPath('transaction.total_amount', 34500)
            ->assertJsonPath(
                'transaction.payment_gateway_url',
                'https://app.sandbox.midtrans.com/snap/v4/redirection/snap-token-game-123'
            )
            ->assertJsonPath('transaction.metadata.gateway', 'midtrans_snap_sandbox');
    }

    public function test_checkout_prefers_midtrans_payment_link_api_and_checks_payment_link_status(): void
    {
        putenv('MIDTRANS_SERVER_KEY=SB-Mid-server-TestKeyForPhpUnit');
        $_ENV['MIDTRANS_SERVER_KEY'] = 'SB-Mid-server-TestKeyForPhpUnit';

        Http::fake([
            'https://api.sandbox.midtrans.com/v1/payment-links' => Http::response([
                'order_id' => 'PL-ORDER-123',
                'payment_url' => 'https://app.sandbox.midtrans.com/payment-links/1234567890',
            ], 200),
            'https://api.sandbox.midtrans.com/v2/*/status' => Http::response([
                'status_code' => '404',
                'status_message' => "Transaction doesn't exist.",
            ], 200),
            'https://api.sandbox.midtrans.com/v1/payment-links/*' => Http::response([
                'order_id' => 'XM-PULSA-PL',
                'last_payment' => [
                    'transaction_status' => 'settlement',
                    'fraud_status' => 'accept',
                ],
            ], 200),
        ]);

        $user = $this->makeUser();

        $checkout = $this->actingAs($user, 'sanctum')
            ->postJson('/api/transactions', [
                'type' => 'pulsa',
                'title' => '10.000 (Transfer Bank BCA)',
                'target_number' => '082273013438',
                'provider' => 'Telkomsel',
                'payment_method' => 'Transfer Bank BCA',
                'amount' => 10000,
                'admin_fee' => 1500,
                'metadata' => [
                    'channel' => 'bca',
                    'await_payment' => true,
                    'payment_flow' => 'midtrans_snap',
                ],
            ]);

        $checkout->assertStatus(201)
            ->assertJsonPath(
                'transaction.payment_gateway_url',
                'https://app.sandbox.midtrans.com/payment-links/1234567890'
            )
            ->assertJsonPath('transaction.metadata.gateway', 'midtrans_payment_link');

        $txId = (int) $checkout->json('transaction.id');

        $this->actingAs($user, 'sanctum')
            ->getJson("/api/transactions/{$txId}/status")
            ->assertStatus(200)
            ->assertJsonPath('transaction.status', 'success')
            ->assertJsonPath('wallet.xema_points', 1000);
    }

    public function test_topup_forwards_bank_channel_to_midtrans_payment_link(): void
    {
        putenv('MIDTRANS_SERVER_KEY=SB-Mid-server-TestKeyForPhpUnit');
        $_ENV['MIDTRANS_SERVER_KEY'] = 'SB-Mid-server-TestKeyForPhpUnit';

        Http::fake([
            'https://api.sandbox.midtrans.com/v1/payment-links' => Http::response([
                'order_id' => 'XM-TOPUP-BNI-123',
                'payment_url' => 'https://app.sandbox.midtrans.com/payment-links/link-topup-bni-123',
            ], 200),
        ]);

        $user = $this->makeUser();

        $checkout = $this->actingAs($user, 'sanctum')
            ->postJson('/api/transactions', [
                'type' => 'topup',
                'provider' => 'Bank BNI',
                'title' => 'Top Up Bank BNI Rp 100.000',
                'payment_method' => 'Midtrans Sandbox Gateway',
                'amount' => 100000,
                'admin_fee' => 0,
                'metadata' => [
                    'channel' => 'bni',
                    'payment_flow' => 'midtrans_payment_link',
                ],
            ]);

        $checkout->assertStatus(201)
            ->assertJsonPath(
                'transaction.payment_gateway_url',
                'https://app.sandbox.midtrans.com/payment-links/link-topup-bni-123'
            )
            ->assertJsonPath('transaction.provider', 'Bank BNI')
            ->assertJsonPath('transaction.metadata.channel', 'bni');

        Http::assertSent(function (HttpClientRequest $req) {
            return str_contains($req->url(), '/v1/payment-links')
                && $req->method() === 'POST'
                && ($req['enabled_payments'] ?? null) === ['bni_va']
                && ($req['transaction_details']['gross_amount'] ?? null) === 100000;
        });
    }

    public function test_topup_retail_channels_indomaret_and_alfamart_forward_to_payment_link(): void
    {
        putenv('MIDTRANS_SERVER_KEY=SB-Mid-server-TestKeyForPhpUnit');
        $_ENV['MIDTRANS_SERVER_KEY'] = 'SB-Mid-server-TestKeyForPhpUnit';

        Http::fake([
            'https://api.sandbox.midtrans.com/v1/payment-links' => Http::response([
                'order_id' => 'XM-TOPUP-RETAIL-123',
                'payment_url' => 'https://app.sandbox.midtrans.com/payment-links/link-retail-123',
            ], 200),
        ]);

        $user = $this->makeUser();

        foreach ([
            ['provider' => 'Indomaret', 'channel' => 'indomaret', 'expected' => ['indomaret']],
            ['provider' => 'Alfamart / Alfamidi', 'channel' => 'alfamart', 'expected' => ['alfamart']],
        ] as $case) {
            $res = $this->actingAs($user, 'sanctum')
                ->postJson('/api/transactions', [
                    'type' => 'topup',
                    'provider' => $case['provider'],
                    'title' => "Top Up {$case['provider']} Rp 50.000",
                    'payment_method' => 'Midtrans Sandbox Gateway',
                    'amount' => 50000,
                    'admin_fee' => 0,
                    'metadata' => [
                        'channel' => $case['channel'],
                        'payment_flow' => 'midtrans_payment_link',
                    ],
                ]);

            $res->assertStatus(201)
                ->assertJsonPath(
                    'transaction.payment_gateway_url',
                    'https://app.sandbox.midtrans.com/payment-links/link-retail-123'
                )
                ->assertJsonPath('transaction.metadata.channel', $case['channel']);

            Http::assertSent(function (HttpClientRequest $req) use ($case) {
                return str_contains($req->url(), '/v1/payment-links')
                    && $req->method() === 'POST'
                    && ($req['enabled_payments'] ?? null) === $case['expected'];
            });
        }
    }

    public function test_dana_payment_link_includes_callbacks_finish_and_verifies_child_order_id_from_purchases(): void
    {
        putenv('MIDTRANS_SERVER_KEY=SB-Mid-server-TestKeyForPhpUnit');
        $_ENV['MIDTRANS_SERVER_KEY'] = 'SB-Mid-server-TestKeyForPhpUnit';

        $parentOrderId = 'XM-PULSA-DANA-999';
        $childOrderId = 'XM-PULSA-DANA-999-1704099999';

        Http::fake([
            'https://api.sandbox.midtrans.com/v1/payment-links' => Http::response([
                'order_id' => $parentOrderId,
                'payment_url' => 'https://app.sandbox.midtrans.com/payment-links/link-dana-999',
            ], 200),
            "https://api.sandbox.midtrans.com/v2/{$parentOrderId}/status" => Http::response([
                'status_code' => '404',
                'status_message' => "Transaction doesn't exist.",
            ], 404),
            "https://api.sandbox.midtrans.com/v1/payment-links/{$parentOrderId}" => Http::response([
                'payment_link_id' => $parentOrderId,
                'purchases' => [
                    [
                        'order_id' => $childOrderId,
                        'payment_status' => 'PENDING',
                        'payment_method' => 'dana',
                    ],
                ],
            ], 200),
            "https://api.sandbox.midtrans.com/v2/{$childOrderId}/status" => Http::response([
                'status_code' => '200',
                'order_id' => $childOrderId,
                'transaction_status' => 'settlement',
                'fraud_status' => 'accept',
            ], 200),
        ]);

        $gateway = app(\App\Services\MidtransGatewayService::class);
        $link = $gateway->createCheckoutLink(
            $parentOrderId,
            11500,
            'annisa@example.com',
            'Pulsa Telkomsel 10.000',
            finishUrl: 'https://xema.local/payment/finish',
            channel: 'dana'
        );

        $this->assertSame('midtrans_payment_link', $link['mode']);
        $this->assertSame('https://app.sandbox.midtrans.com/payment-links/link-dana-999', $link['url']);

        Http::assertSent(function (HttpClientRequest $req) {
            return str_contains($req->url(), '/v1/payment-links')
                && $req->method() === 'POST'
                && ($req['enabled_payments'] ?? null) === ['dana']
                && ($req['callbacks']['finish'] ?? null) === 'https://xema.local/payment/finish';
        });

        $resolvedStatus = $gateway->checkOrderStatus($parentOrderId, $link['url']);
        $this->assertSame('settlement', $resolvedStatus);

        $topupUser = $this->makeUser();
        $topupUser->update(['name' => 'Annisa Liandes', 'phone' => '082273013438']);
        $this->actingAs($topupUser, 'sanctum')
            ->postJson('/api/transactions', [
                'type' => 'topup',
                'title' => 'Top Up Alfamart Rp 50.000',
                'provider' => 'Alfamart / Alfamidi',
                'payment_method' => 'Midtrans Sandbox Gateway',
                'amount' => 50000,
                'metadata' => [
                    'payment_flow' => 'midtrans_payment_link',
                    'channel' => 'alfamart',
                ],
            ])
            ->assertStatus(201);

        Http::assertSent(function (HttpClientRequest $req) {
            return str_contains($req->url(), '/v1/payment-links')
                && $req->method() === 'POST'
                && ($req['customer_details']['first_name'] ?? null) === 'Annisa'
                && ($req['customer_details']['last_name'] ?? null) === 'Liandes'
                && ($req['customer_details']['phone'] ?? null) === '082273013438';
        });
    }

    public function test_midtrans_webhook_acknowledges_dashboard_test_notification_and_child_order_id(): void
    {
        $testOrderId = 'payment_notif_test_G123456789_1704100000';

        $this->postJson('/api/midtrans/webhook', [
            'order_id' => $testOrderId,
            'status_code' => '200',
            'gross_amount' => '10000.00',
            'transaction_status' => 'settlement',
            'signature_key' => 'dummy-test-signature',
        ])->assertStatus(200)->assertJsonPath('status', 'ok');

        $user = $this->makeUser();
        $tx = Transaction::create([
            'user_id' => $user->id,
            'reference_no' => 'XM-TOPUP-DANA-777',
            'type' => 'topup',
            'title' => 'Top Up DANA Rp 50.000',
            'provider' => 'DANA',
            'payment_method' => 'Midtrans Sandbox Gateway',
            'amount' => 50000,
            'admin_fee' => 0,
            'total_amount' => 50000,
            'status' => 'pending',
        ]);

        $serverKey = (string) env('MIDTRANS_SERVER_KEY', '');
        $childOrderId = 'XM-TOPUP-DANA-777-1704100123';
        $childSig = $serverKey !== ''
            ? hash('sha512', $childOrderId.'200'.'50000.00'.$serverKey)
            : '';

        $this->postJson('/api/midtrans/webhook', [
            'order_id' => $childOrderId,
            'status_code' => '200',
            'gross_amount' => '50000.00',
            'transaction_status' => 'settlement',
            'signature_key' => $childSig,
        ])->assertStatus(200)->assertJsonPath('transaction.status', 'success');

        $this->assertSame('success', $tx->fresh()->status);
        $this->assertSame(150000, (int) $user->wallet()->firstOrFail()->balance);
    }

    public function test_check_midtrans_topup_resolves_payment_link_slug_when_v2_parent_is_pending_and_index_syncs(): void
    {
        putenv('MIDTRANS_SERVER_KEY=SB-Mid-server-TestKeyForPhpUnit');
        $_ENV['MIDTRANS_SERVER_KEY'] = 'SB-Mid-server-TestKeyForPhpUnit';

        $user = $this->makeUser();
        $tx = Transaction::create([
            'user_id' => $user->id,
            'reference_no' => 'XM-TOPUP-SLUG-999',
            'type' => 'topup',
            'title' => 'Top Up BCA Rp 75.000',
            'provider' => 'Bank BCA',
            'payment_method' => 'Midtrans Sandbox Gateway',
            'amount' => 75000,
            'admin_fee' => 0,
            'total_amount' => 75000,
            'status' => 'pending',
            'payment_gateway_url' => 'https://app.sandbox.midtrans.com/payment-links/custom-slug-999',
        ]);

        Http::fake([
            'https://api.sandbox.midtrans.com/v2/XM-TOPUP-SLUG-999/status' => Http::response([
                'status_code' => '200',
                'order_id' => 'XM-TOPUP-SLUG-999',
                'gross_amount' => '75000.00',
                'currency' => 'IDR',
                'transaction_status' => 'pending',
            ], 200),
            'https://api.sandbox.midtrans.com/v1/payment-links/custom-slug-999' => Http::response([
                'order_id' => 'XM-TOPUP-SLUG-999',
                'purchases' => [
                    [
                        'order_id' => 'XM-TOPUP-SLUG-999-abc123',
                        'payment_status' => 'PENDING',
                    ],
                ],
            ], 200),
            'https://api.sandbox.midtrans.com/v2/XM-TOPUP-SLUG-999-abc123/status' => Http::response([
                'status_code' => '200',
                'order_id' => 'XM-TOPUP-SLUG-999-abc123',
                'transaction_status' => 'settlement',
                'fraud_status' => 'accept',
            ], 200),
        ]);

        $response = $this->actingAs($user, 'sanctum')
            ->postJson('/api/topups/midtrans/check', [
                'reference' => $tx->reference_no,
            ]);

        $response->assertStatus(200)
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('transaction.status', 'success')
            ->assertJsonPath('wallet.balance', 175000);

        $tx2 = Transaction::create([
            'user_id' => $user->id,
            'reference_no' => 'XM-TOPUP-IDX-888',
            'type' => 'topup',
            'title' => 'Top Up BRI Rp 25.000',
            'provider' => 'Bank BRI',
            'payment_method' => 'Midtrans Sandbox Gateway',
            'amount' => 25000,
            'admin_fee' => 0,
            'total_amount' => 25000,
            'status' => 'pending',
            'payment_gateway_url' => 'https://app.sandbox.midtrans.com/payment-links/idx-slug-888',
        ]);

        Http::fake([
            'https://api.sandbox.midtrans.com/v2/XM-TOPUP-IDX-888/status' => Http::response([
                'status_code' => '404',
            ], 200),
            'https://api.sandbox.midtrans.com/v1/payment-links/idx-slug-888' => Http::response([
                'last_payment' => [
                    'transaction_status' => 'settlement',
                    'fraud_status' => 'accept',
                ],
            ], 200),
        ]);

        $indexResp = $this->actingAs($user, 'sanctum')->getJson('/api/transactions');
        $indexResp->assertStatus(200);
        $this->assertSame('success', $tx2->fresh()->status);
        $this->assertSame(200000, (int) $user->wallet()->firstOrFail()->balance);
    }

    public function test_resolves_midtrans_merchant_id_from_payment_link_purchase_v2_status(): void
    {
        $serverKey = 'SB-Mid-server-MerchantLookupKey';
        putenv('MIDTRANS_MERCHANT_ID=');
        unset($_ENV['MIDTRANS_MERCHANT_ID']);
        putenv("MIDTRANS_SERVER_KEY={$serverKey}");
        $_ENV['MIDTRANS_SERVER_KEY'] = $serverKey;
        \Illuminate\Support\Facades\Cache::forget('midtrans_merchant_id_' . sha1($serverKey));

        $user = $this->makeUser();
        $tx = Transaction::create([
            'user_id' => $user->id,
            'reference_no' => 'XM-TOPUP-INDOMARET-123',
            'type' => 'topup',
            'title' => 'Top Up Indomaret Rp 50.000',
            'provider' => 'Indomaret',
            'payment_method' => 'Midtrans Sandbox Gateway',
            'amount' => 50000,
            'admin_fee' => 0,
            'total_amount' => 50000,
            'status' => 'pending',
            'payment_gateway_url' => 'https://app.sandbox.midtrans.com/payment-links/indomaret-slug-123',
        ]);

        Http::fake([
            'https://api.sandbox.midtrans.com/v2/XM-TOPUP-INDOMARET-123/status' => Http::response([
                'status_code' => '404',
            ], 200),
            'https://api.sandbox.midtrans.com/v1/payment-links/indomaret-slug-123' => Http::response([
                'purchases' => [
                    [
                        'order_id' => 'XM-TOPUP-INDOMARET-123-child1',
                        'payment_status' => 'pending',
                    ],
                ],
            ], 200),
            'https://api.sandbox.midtrans.com/v2/XM-TOPUP-INDOMARET-123-child1/status' => Http::response([
                'status_code' => '201',
                'merchant_id' => 'G123456789',
                'payment_type' => 'cstore',
                'transaction_status' => 'pending',
            ], 200),
        ]);

        $response = $this->actingAs($user, 'sanctum')
            ->getJson('/api/transactions/midtrans/merchant-id?reference=' . $tx->reference_no);

        $response->assertStatus(200)
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('merchant_id', 'G123456789');
    }
}
