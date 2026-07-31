<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('app_requirements', function (Blueprint $table) {
            /*
             * The switch an administrator actually reaches for.
             *
             * Turning the gate off by setting min_build back to 0 works, but it
             * throws the configured floor away — so putting it back means
             * remembering what it was. This is separate from the numbers: flip
             * it off and the app shows nothing while the floor stays on record,
             * flip it on and the same floor is in force again.
             *
             * Default true, which changes nothing: a row with min_build 0 still
             * blocks nobody.
             */
            $table->boolean('is_active')->default(true)->after('platform');
        });
    }

    public function down(): void
    {
        Schema::table('app_requirements', function (Blueprint $table) {
            $table->dropColumn('is_active');
        });
    }
};
