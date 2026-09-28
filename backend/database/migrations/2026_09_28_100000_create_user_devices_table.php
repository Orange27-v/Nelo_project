<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('user_devices', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('device_fingerprint', 64)->index();
            $table->string('platform', 20)->default('android');
            $table->string('device_model', 100)->nullable();
            $table->boolean('is_physical')->default(true);
            $table->boolean('is_banned')->default(false);
            $table->timestamp('first_seen_at')->useCurrent();
            $table->timestamp('last_active_at')->useCurrent();
            $table->timestamp('last_claimed_at')->nullable();
            $table->timestamps();

            $table->unique(['user_id', 'device_fingerprint']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('user_devices');
    }
};
