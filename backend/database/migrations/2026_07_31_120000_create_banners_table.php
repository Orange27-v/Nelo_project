<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        /*
         * The promotional slider on the customer home screen.
         *
         * These used to be three JPEGs compiled into the app, which meant
         * changing a promotion meant shipping a release and waiting on a store
         * review. The file itself lives on the public disk; only its path is
         * kept here.
         */
        Schema::create('banners', function (Blueprint $table) {
            $table->id();

            // For the admin list. Never shown to a customer — the artwork
            // carries its own words.
            $table->string('title');

            // Relative to the public disk, e.g. "banners/abc.jpg". Stored as a
            // path rather than a URL so the host can change without a
            // migration, and so the file can be deleted when the row is.
            $table->string('image_path');

            // Where a tap goes. Null means the banner is not tappable, which
            // is the honest default for an announcement.
            $table->string('link_url')->nullable();

            $table->unsignedInteger('position')->default(0);
            $table->boolean('is_active')->default(true);

            // An empty window means "now". Both ends are optional so a
            // promotion can start today and run until somebody stops it.
            $table->timestamp('starts_at')->nullable();
            $table->timestamp('ends_at')->nullable();

            $table->timestamps();

            // The one query the customer app makes: active, in window, ordered.
            $table->index(['is_active', 'position'], 'banners_visible_index');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('banners');
    }
};
