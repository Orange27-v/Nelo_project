<?php

declare(strict_types=1);

namespace Database\Seeders;

use App\Models\Admin;
use Illuminate\Database\Seeder;

/**
 * The first administrator, so there is a way into the back office.
 *
 * Local only — seeding a known password into production is how the back
 * office ends up belonging to someone else.
 */
class AdminSeeder extends Seeder
{
    public function run(): void
    {
        if (app()->isProduction()) {
            $this->command->warn('Refusing to seed an administrator in production.');

            return;
        }

        Admin::updateOrCreate(
            ['email' => 'owner@nelo.app'],
            [
                'name' => 'Nelo Owner',
                'password' => 'password',
                'role' => Admin::OWNER,
            ],
        );

        $this->command->info('Admin seeded: owner@nelo.app / password');
    }
}
