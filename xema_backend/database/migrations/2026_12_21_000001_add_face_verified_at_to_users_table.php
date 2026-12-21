<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('users')) {
            return;
        }

        Schema::table('users', function (Blueprint $table): void {
            if (! Schema::hasColumn('users', 'face_verified_at')) {
                $table->timestamp('face_verified_at')->nullable()->after('pin_hash');
            }
        });
    }

    public function down(): void
    {
        // Pertahankan kolom agar riwayat verifikasi wajah pengguna tidak hilang.
    }
};
