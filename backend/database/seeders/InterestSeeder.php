<?php

declare(strict_types=1);

namespace Database\Seeders;

use App\Models\Interest;
use Illuminate\Database\Seeder;

/**
 * The category vocabulary, taken from `nelo/lib/config/interests.dart`.
 *
 * Seeded by slug, so re-running renames a category rather than duplicating it
 * — which matters because a customer's chosen categories are their consent
 * boundary, and losing them would silently make that customer unreachable.
 *
 * The JSON was generated from the Dart source; the app's list contains
 * 'Graphic Design' twice (interests.dart:58 and :251) and the duplicate is
 * dropped here.
 */
class InterestSeeder extends Seeder
{
    public function run(): void
    {
        $path = database_path('data/interests.json');

        $interests = json_decode(file_get_contents($path), true, flags: JSON_THROW_ON_ERROR);

        foreach ($interests as $interest) {
            Interest::updateOrCreate(
                ['slug' => $interest['slug']],
                [
                    'name' => $interest['name'],
                    'group' => $interest['group'],
                    'position' => $interest['position'],
                    'is_active' => true,
                ],
            );
        }
    }
}
