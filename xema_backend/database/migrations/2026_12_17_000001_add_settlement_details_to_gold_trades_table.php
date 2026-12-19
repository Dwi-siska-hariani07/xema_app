<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('gold_trades', function (Blueprint $table) {
            $table->unsignedBigInteger('admin_fee')->default(0);
            $table->unsignedBigInteger('total_amount')->default(0);
            $table->string('status')->default('success');
        });

        DB::table('gold_trades')->update(['total_amount' => DB::raw('amount - tax')]);
    }

    public function down(): void
    {
        Schema::table('gold_trades', function (Blueprint $table) {
            $table->dropColumn(['admin_fee', 'total_amount', 'status']);
        });
    }
};
