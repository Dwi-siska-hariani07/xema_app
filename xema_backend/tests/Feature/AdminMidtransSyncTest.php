<?php

namespace Tests\Feature;

use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;
use Tests\TestCase;

class AdminMidtransSyncTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        Schema::table('users', function (Blueprint $table) {
            if (! Schema::hasColumn('users', 'role')) {
                $table->string('role')->default('user');
            }
            if (! Schema::hasColumn('users', 'phone')) {
                $table->string('phone')->nullable();
            }
            if (! Schema::hasColumn('users', 'auth_provider')) {
                $table->string('auth_provider')->default('email');
            }
            if (! Schema::hasColumn('users', 'firebase_uid')) {
                $table->string('firebase_uid')->nullable();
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

    public function test_admin_can_view_gateway_stats_and_sync_pending_midtrans_transaction(): void
    {
        putenv('MIDTRANS_SERVER_KEY=SB-Mid-server-TestKeyForPhpUnit');
        $_ENV['MIDTRANS_SERVER_KEY'] = 'SB-Mid-server-TestKeyForPhpUnit';

        $admin = User::factory()->create(['role' => 'admin']);
        $customer = User::factory()->create([
            'role' => 'user',
            'firebase_uid' => 'uid-'.Str::random(8),
        ]);
        Wallet::create([
            'user_id' => $customer->id,
            'balance' => 50000,
            'xema_points' => 0,
            'gold_grams' => 0,
        ]);

        $pendingTx = Transaction::create([
            'user_id' => $customer->id,
            'reference_no' => 'XM-PULSA-ADMIN-SYNC',
            'type' => 'pulsa',
            'title' => '10.000 (Transfer Bank BCA)',
            'target_number' => '082273013438',
            'provider' => 'Telkomsel',
            'payment_method' => 'Transfer Bank BCA',
            'amount' => 10000,
            'admin_fee' => 1500,
            'total_amount' => 11500,
            'status' => 'pending',
            'payment_gateway_url' => 'https://app.sandbox.midtrans.com/snap/v4/redirection/admin-sync-tok',
        ]);

        // Non-admin must receive 403
        $this->actingAs($customer)
            ->post("/admin/transactions/{$pendingTx->id}/sync")
            ->assertStatus(403);

        // Dashboard renders top bar with Xema logo + role, right-corner bell dropdown, clickable KPI/Gateway cards, and floating bar/doughnut charts
        $this->actingAs($admin)
            ->get('/admin')
            ->assertStatus(200)
            ->assertSee('images/xema-logo.png')
            ->assertSee('Administrator')
            ->assertSee('Notifikasi Terbaru')
            ->assertSee('Menunggu Bayar (Pending)')
            ->assertSee('Via Link Midtrans')
            ->assertSee('Pendapatan Biaya Admin')
            ->assertSee('floating-chart-card')
            ->assertSee('volumeChart')
            ->assertSee('typeDoughnut')
            ->assertDontSee('>Grafik Batang<', false)
            ->assertDontSee('>Grafik Donat<', false)
            ->assertDontSee('>Akun Profil<', false)
            ->assertDontSee('>Notifikasi<', false);

        // Admin profile page renders and updates profile details via edit modal
        $this->actingAs($admin)
            ->get('/admin/profile')
            ->assertStatus(200)
            ->assertSee('Akun Profil Admin Xema')
            ->assertSee('editProfileModal');

        $this->actingAs($admin)
            ->post('/admin/profile', [
                'name' => 'Annisa Super Admin',
                'phone' => '082273013438',
            ])
            ->assertRedirect()
            ->assertSessionHas('success');

        $this->assertSame('Annisa Super Admin', $admin->fresh()->name);

        // Updating profile with another user's phone number must return validation error instead of 500
        User::factory()->create(['role' => 'user', 'phone' => '085119940701']);
        $this->actingAs($admin)
            ->from('/admin/profile')
            ->post('/admin/profile', [
                'name' => 'Annisa Super Admin',
                'phone' => '085119940701',
            ])
            ->assertRedirect('/admin/profile')
            ->assertSessionHasErrors('phone');

        // Transactions view supports status=pending & gateway=midtrans filters, Link Pembayaran label, and CSV export
        $this->actingAs($admin)
            ->get('/admin/transactions?status=pending&gateway=midtrans')
            ->assertStatus(200)
            ->assertSee('XM-PULSA-ADMIN-SYNC')
            ->assertSee('Sync Midtrans')
            ->assertSee('Link Pembayaran')
            ->assertSee('Unduh CSV')
            ->assertDontSee('Midtrans Snap');

        $csvResponse = $this->actingAs($admin)
            ->get('/admin/transactions/export?status=pending');
        $csvResponse->assertStatus(200);
        $this->assertStringContainsString('text/csv', (string) $csvResponse->headers->get('content-type'));
        $this->assertStringContainsString('XM-PULSA-ADMIN-SYNC', $csvResponse->streamedContent());

        // Sync calls Midtrans (with 403 -> Snap fallback) and settles transaction
        Http::fake([
            'https://api.sandbox.midtrans.com/v2/XM-PULSA-ADMIN-SYNC/status' => Http::response(['error' => 'Access denied'], 403),
            'https://app.sandbox.midtrans.com/snap/v1/transactions/admin-sync-tok' => Http::response([
                'error_messages' => ['transaction has been succeed'],
            ], 409),
        ]);

        $this->actingAs($admin)
            ->post("/admin/transactions/{$pendingTx->id}/sync")
            ->assertRedirect()
            ->assertSessionHas('success');

        $this->assertSame('success', $pendingTx->fresh()->status);
        $this->assertSame(1000, Wallet::where('user_id', $customer->id)->firstOrFail()->xema_points);
    }

    public function test_admin_login_page_renders_xema_illustration_and_authenticates_admin(): void
    {
        $admin = User::factory()->create([
            'role' => 'admin',
            'email' => 'admin-ui@xema.id',
            'password' => bcrypt('secret123'),
        ]);

        $this->get('/admin/login')
            ->assertStatus(200)
            ->assertSee('Masuk Admin')
            ->assertSee('images/xema-hands.png')
            ->assertSee('Ingat sesi masuk');

        $this->post('/admin/login', [
            'email' => $admin->email,
            'password' => 'secret123',
        ])->assertRedirect('/admin');
    }

    public function test_admin_notifications_page_shows_history_modal_trigger_without_firebase_jargon(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);

        $this->actingAs($admin)
            ->get('/admin/notifications')
            ->assertStatus(200)
            ->assertSee('Riwayat Notifikasi')
            ->assertSee('Buat Notifikasi')
            ->assertSee('createNotificationModal')
            ->assertSee('Status Baca')
            ->assertDontSee('Firebase')
            ->assertDontSee('FCM')
            ->assertDontSee('layar HP');

        $this->actingAs($admin)
            ->post('/admin/notifications/send', [
                'type' => 'promo',
                'title' => 'Pembaruan Layanan Xema',
                'body' => 'Layanan dompet digital berjalan normal.',
            ])
            ->assertRedirect()
            ->assertSessionHas('success', 'Notifikasi berhasil dikirim ke kotak masuk seluruh pengguna.');
    }

    public function test_admin_ewallets_and_users_pages_render_summary_cards_and_clean_modal(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);

        $this->actingAs($admin)
            ->get('/admin/ewallets')
            ->assertStatus(200)
            ->assertSee('Tambah Akun')
            ->assertSee('createEwalletModal')
            ->assertSee('Total Akun Terdaftar')
            ->assertDontSee('Direktori Sandbox');

        $this->actingAs($admin)
            ->post('/admin/ewallets', [
                'merchant' => 'DANA',
                'phone' => '082273013438',
                'account_name' => 'Annisa Liandes',
            ])
            ->assertRedirect()
            ->assertSessionHas('success');

        $this->actingAs($admin)
            ->get('/admin/users')
            ->assertStatus(200)
            ->assertSee('Metode Masuk')
            ->assertSee('Total Saldo Dompet')
            ->assertSee('Riwayat')
            ->assertDontSee('topupModal')
            ->assertDontSee('Firebase Auth');
    }
}
