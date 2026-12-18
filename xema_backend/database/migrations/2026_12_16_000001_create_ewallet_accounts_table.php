<?php

use App\Models\EwalletAccount;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('ewallet_accounts')) {
            Schema::create('ewallet_accounts', function (Blueprint $table) {
                $table->id();
                $table->string('merchant', 30);
                $table->string('phone', 20);
                $table->string('account_name', 120);
                $table->boolean('is_active')->default(true);
                $table->timestamps();

                $table->unique(['merchant', 'phone']);
            });
        }

        EwalletAccount::seedDefaultsIfEmpty();
    }

    public function down(): void
    {
        Schema::dropIfExists('ewallet_accounts');
    }
};
