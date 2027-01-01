<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        $columns = array_column(Schema::getColumns('users'), 'name');

        Schema::table('users', function (Blueprint $table) use ($columns): void {
            if (! in_array('ktp_number', $columns, true)) {
                $table->string('ktp_number', 24)->nullable()->after('address');
            }
            if (! in_array('ktp_file_name', $columns, true)) {
                $table->string('ktp_file_name', 120)->nullable()->after('ktp_number');
            }
            if (! in_array('avatar_base64', $columns, true)) {
                $table->longText('avatar_base64')->nullable()->after('avatar_url');
            }
            if (! in_array('ktp_photo_base64', $columns, true)) {
                $table->longText('ktp_photo_base64')->nullable()->after('ktp_file_name');
            }
        });
    }

    public function down(): void
    {
        $columns = array_column(Schema::getColumns('users'), 'name');

        Schema::table('users', function (Blueprint $table) use ($columns): void {
            foreach (['ktp_number', 'ktp_file_name', 'avatar_base64', 'ktp_photo_base64'] as $col) {
                if (in_array($col, $columns, true)) {
                    $table->dropColumn($col);
                }
            }
        });
    }
};
