<?php

namespace Tests\Feature;

use App\Mail\OutgoingTransactionNotificationMail;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class OutgoingTransactionEmailTest extends TestCase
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
    }

    public function test_sends_gmail_notification_on_successful_outgoing_game_purchase(): void
    {
        Mail::fake();

        $user = User::factory()->create([
            'name' => 'Lisa Arunia',
            'email' => 'lisaarunia@gmail.com',
        ]);

        Wallet::create([
            'user_id' => $user->id,
            'balance' => 500000,
            'xema_points' => 2500,
            'gold_grams' => 0,
        ]);

        $response = $this->actingAs($user, 'sanctum')
            ->postJson('/api/transactions', [
                'type' => 'game',
                'title' => 'Mobile Legends: Bang Bang 70 Diamonds',
                'target_number' => '490061864 (2489) • L’ravuelle',
                'provider' => 'Mobile Legends: Bang Bang',
                'payment_method' => 'Saldo Xema Wallet',
                'amount' => 33000,
                'admin_fee' => 0,
            ]);

        $response->assertCreated();

        Mail::assertSent(OutgoingTransactionNotificationMail::class, function ($mail) use ($user) {
            return $mail->hasTo($user->email)
                && $mail->transaction->type === 'game'
                && (int) $mail->transaction->total_amount === 33000;
        });
    }

    public function test_waits_for_settlement_before_sending_email_on_bank_va_and_skips_topup(): void
    {
        Mail::fake();
        Http::fake();

        $user = User::factory()->create([
            'email' => 'pelanggan@gmail.com',
        ]);

        Wallet::create([
            'user_id' => $user->id,
            'balance' => 100000,
            'xema_points' => 0,
            'gold_grams' => 0,
        ]);

        // 1. Top up masuk -> TIDAK mengirim email pengeluaran
        $this->actingAs($user, 'sanctum')
            ->postJson('/api/transactions', [
                'type' => 'topup',
                'title' => 'Isi Saldo BCA',
                'payment_method' => 'Transfer Bank BCA',
                'amount' => 50000,
                'admin_fee' => 0,
            ])
            ->assertCreated();

        Mail::assertNothingSent();

        // 2. Pembayaran VA masih pending -> belum kirim email
        $pendingResp = $this->actingAs($user, 'sanctum')
            ->postJson('/api/transactions', [
                'type' => 'game',
                'title' => 'Roblox 80 Robux',
                'target_number' => 'XemaPlayer_07',
                'provider' => 'Roblox',
                'payment_method' => 'Transfer Bank BCA',
                'amount' => 16000,
                'admin_fee' => 1500,
                'metadata' => [
                    'channel' => 'BCA',
                    'await_payment' => true,
                ],
            ])
            ->assertCreated();

        Mail::assertNothingSent();

        // 3. Setelah webhook/settlement sukses -> email pengeluaran dikirim
        $ref = $pendingResp->json('transaction.reference_no');
        $tx = Transaction::where('reference_no', $ref)->firstOrFail();

        \App\Http\Controllers\Api\TransactionController::settlePending(
            $tx,
            app(\App\Services\FcmService::class)
        );

        Mail::assertSent(OutgoingTransactionNotificationMail::class, function ($mail) use ($user, $ref) {
            return $mail->hasTo($user->email)
                && $mail->transaction->reference_no === $ref
                && (int) $mail->transaction->total_amount === 17500;
        });
    }
}

