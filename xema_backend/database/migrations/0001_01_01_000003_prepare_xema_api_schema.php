<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        $userColumns = array_column(Schema::getColumns('users'), 'nullable', 'name');

        Schema::table('users', function (Blueprint $table) use ($userColumns): void {
            if (! array_key_exists('phone', $userColumns)) {
                $table->string('phone', 20)->nullable();
            }
            if (! array_key_exists('birth_date', $userColumns)) {
                $table->date('birth_date')->nullable();
            }
            if (! array_key_exists('firebase_uid', $userColumns)) {
                $table->string('firebase_uid')->nullable()->unique();
            }
            if (! array_key_exists('auth_provider', $userColumns)) {
                $table->string('auth_provider', 30)->default('email');
            }
            if (! array_key_exists('fcm_token', $userColumns)) {
                $table->text('fcm_token')->nullable();
            }
            if (! array_key_exists('role', $userColumns)) {
                $table->string('role', 20)->default('user');
            }
            if (! array_key_exists('avatar_url', $userColumns)) {
                $table->string('avatar_url')->nullable();
            }
            if (! array_key_exists('address', $userColumns)) {
                $table->text('address')->nullable();
            }
            if (! array_key_exists('latitude', $userColumns)) {
                $table->decimal('latitude', 10, 7)->nullable();
            }
            if (! array_key_exists('longitude', $userColumns)) {
                $table->decimal('longitude', 10, 7)->nullable();
            }
            if ($userColumns['password'] === false) {
                $table->string('password')->nullable()->change();
            }
        });

        if (! Schema::hasTable('personal_access_tokens')) {
            Schema::create('personal_access_tokens', function (Blueprint $table): void {
                $table->id();
                $table->morphs('tokenable');
                $table->string('name');
                $table->string('token', 64)->unique();
                $table->text('abilities')->nullable();
                $table->timestamp('last_used_at')->nullable();
                $table->timestamp('expires_at')->nullable()->index();
                $table->timestamps();
            });
        }

        if (! Schema::hasTable('push_notifications')) {
            Schema::create('push_notifications', function (Blueprint $table): void {
                $table->id();
                $table->foreignId('user_id')->nullable()->constrained()->cascadeOnDelete();
                $table->string('title');
                $table->text('body');
                $table->string('type', 30)->default('system');
                $table->boolean('is_read')->default(false);
                $table->string('fcm_status', 30)->default('simulated');
                $table->timestamps();
            });
        }

        if (! Schema::hasTable('shipments')) {
            Schema::create('shipments', function (Blueprint $table): void {
                $table->id();
                $table->foreignId('user_id')->constrained()->cascadeOnDelete();
                $table->string('tracking_number', 50)->unique();
                $table->string('item_name')->default('Kartu Fisik Xema Member');
                $table->string('courier', 30);
                $table->string('service', 40);
                $table->string('origin_city', 80)->default('Jakarta Pusat');
                $table->string('destination_city', 80);
                $table->text('destination_address');
                $table->decimal('latitude', 10, 7)->nullable();
                $table->decimal('longitude', 10, 7)->nullable();
                $table->unsignedInteger('weight_gram')->default(200);
                $table->unsignedBigInteger('shipping_cost')->default(15000);
                $table->string('etd', 30)->nullable();
                $table->string('status', 30)->default('pending');
                $table->timestamps();
            });
        }
    }

    public function down(): void
    {
        // Existing Xema installations already use these tables and columns.
    }
};
