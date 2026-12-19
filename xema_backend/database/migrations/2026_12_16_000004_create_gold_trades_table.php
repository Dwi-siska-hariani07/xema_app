<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // The original db_xema dump already contains wallets and transactions.
        if (!Schema::hasTable('wallets')) {
            Schema::create('wallets', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id')->unique()->constrained();
                $table->unsignedBigInteger('balance')->default(0);
                $table->unsignedInteger('xema_points')->default(0);
                $table->decimal('gold_grams', 14, 4)->default(0);
                $table->timestamps();
            });
        } elseif (!Schema::hasColumn('wallets', 'gold_grams')) {
            Schema::table('wallets', function (Blueprint $table) {
                $table->decimal('gold_grams', 14, 4)->default(0);
            });
        }
        if (!Schema::hasTable('transactions')) {
            Schema::create('transactions', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id')->constrained();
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

        Schema::create('gold_trades', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained();
            $table->string('request_id', 64);
            $table->unique(['user_id', 'request_id']);
            $table->string('reference_no')->unique();
            $table->date('trade_day');
            $table->string('side', 4);
            $table->index(['user_id', 'trade_day', 'side']);
            $table->unsignedInteger('units');
            $table->unsignedBigInteger('amount');
            $table->unsignedBigInteger('price');
            $table->unsignedBigInteger('tax');
            $table->unsignedBigInteger('cost_after')->nullable();
            $table->string('executed_at', 32);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('gold_trades');
    }
};
