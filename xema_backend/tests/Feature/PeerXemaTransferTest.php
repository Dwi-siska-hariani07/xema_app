<?php

namespace Tests\Feature;

use App\Models\PushNotification;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PeerXemaTransferTest extends TestCase
{
    use RefreshDatabase;

    public function test_sending_sesama_xema_credits_recipient_wallet_history_and_notifications(): void
    {
        $sender = User::factory()->create([
            'name' => 'Annisa',
            'phone' => '082273013438',
        ]);
        Wallet::create(['user_id' => $sender->id, 'balance' => 150000, 'xema_points' => 0, 'gold_grams' => 0]);

        $recipient = User::factory()->create([
            'name' => 'Zahra',
            'phone' => '082163361537',
        ]);
        Wallet::create(['user_id' => $recipient->id, 'balance' => 25000, 'xema_points' => 0, 'gold_grams' => 0]);

        $response = $this->actingAs($sender, 'sanctum')->postJson('/api/transactions', [
            'type' => 'ewallet',
            'title' => 'Top Up E-Wallet Xema',
            'target_number' => '+62 821-6336-1537',
            'provider' => 'Xema',
            'payment_method' => 'Saldo Xema Wallet',
            'amount' => 50000,
            'admin_fee' => 0,
        ]);

        $response->assertStatus(201)
            ->assertJsonPath('transaction.status', 'success')
            ->assertJsonPath('wallet.balance', 100000);

        $this->assertSame(75000, (int) $recipient->wallet()->firstOrFail()->balance);

        $this->assertDatabaseHas('transactions', [
            'user_id' => $recipient->id,
            'type' => 'topup',
            'provider' => 'Xema',
            'payment_method' => 'Transfer Sesama Xema',
            'amount' => 50000,
            'total_amount' => 50000,
            'status' => 'success',
        ]);

        $this->assertDatabaseHas('push_notifications', [
            'user_id' => $recipient->id,
            'title' => 'Saldo Xema Masuk',
            'type' => 'transaction',
        ]);

        $this->assertDatabaseHas('push_notifications', [
            'user_id' => $sender->id,
            'title' => 'Transaksi Xema Berhasil',
            'type' => 'transaction',
        ]);

        $selfTransfer = $this->actingAs($sender, 'sanctum')->postJson('/api/transactions', [
            'type' => 'ewallet',
            'title' => 'Top Up E-Wallet Xema',
            'target_number' => '082273013438',
            'provider' => 'Xema',
            'payment_method' => 'Saldo Xema Wallet',
            'amount' => 10000,
            'admin_fee' => 0,
        ]);
        $selfTransfer->assertStatus(422);
        $this->assertSame(100000, (int) $sender->wallet()->firstOrFail()->balance);
    }
}
