<?php

declare(strict_types=1);

namespace Database\Seeders;

use App\Models\Banner;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Storage;

/**
 * The carousel slides that used to be compiled into the app.
 *
 * Registers whatever artwork is already sitting in the banners directory on
 * the public disk, rather than shipping the binaries through this file. Safe
 * to run twice: rows are keyed on the path, so a second run updates rather
 * than duplicates.
 *
 * A host with no artwork seeds nothing, which is correct — an empty carousel
 * is a state the app handles by collapsing it.
 */
class BannerSeeder extends Seeder
{
    public function run(): void
    {
        $files = collect(Storage::disk('public')->files(Banner::DIRECTORY))
            ->filter(fn (string $path) => in_array(
                strtolower(pathinfo($path, PATHINFO_EXTENSION)),
                ['jpg', 'jpeg', 'png', 'webp'],
                true,
            ))
            ->sort()
            ->values();

        if ($files->isEmpty()) {
            $this->command->warn(
                'No banner artwork in storage/app/public/'.Banner::DIRECTORY.' — nothing seeded.'
            );

            return;
        }

        $files->each(function (string $path, int $index): void {
            Banner::updateOrCreate(
                ['image_path' => $path],
                [
                    // Only ever read in the back office; the artwork carries
                    // its own words on the screen itself.
                    'title' => 'Slide '.($index + 1),
                    'position' => $index,
                    'is_active' => true,
                ],
            );
        });

        $this->command->info("Banners seeded: {$files->count()}");
    }
}
