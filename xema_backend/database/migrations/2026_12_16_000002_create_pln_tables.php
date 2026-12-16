<?php

use App\Models\PlnCustomer;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('pln_customers')) {
            Schema::create('pln_customers', function (Blueprint $table) {
                $table->id();
                $table->string('idpel', 20)->unique();
                $table->string('nama_pelanggan', 120);
                $table->string('tarif_daya', 40)->default('R1/900');
                $table->string('tipe_layanan', 20);
                $table->string('periode_tagihan', 30)->nullable();
                $table->unsignedInteger('jumlah_lembar')->default(0);
                $table->unsignedBigInteger('nominal_tagihan')->default(0);
                $table->unsignedBigInteger('denda')->default(0);
                $table->boolean('status_lunas')->default(false);
                $table->timestamps();
            });
        }

        if (! Schema::hasTable('pln_transactions')) {
            Schema::create('pln_transactions', function (Blueprint $table) {
                $table->id();
                $table->string('order_id', 64)->unique();
                $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
                $table->string('idpel', 20);
                $table->string('tipe_layanan', 20);
                $table->unsignedBigInteger('nominal');
                $table->unsignedBigInteger('admin_bank')->default(1500);
                $table->unsignedBigInteger('total_bayar');
                $table->string('status', 20)->default('PENDING');
                $table->string('token_stroom', 32)->nullable();
                $table->string('nomor_referensi', 40)->nullable();
                $table->string('midtrans_snap_token', 120)->nullable();
                $table->string('midtrans_redirect_url', 512)->nullable();
                $table->timestamps();
            });
        }

        PlnCustomer::seedDefaultsIfEmpty();
    }

    public function down(): void
    {
        Schema::dropIfExists('pln_transactions');
        Schema::dropIfExists('pln_customers');
    }
};
