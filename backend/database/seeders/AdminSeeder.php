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

        // Read from the environment rather than written here: this file is
        // in version control and a password committed to it is a password
        // everyone with repository access has.
        $email = (string) env('ADMIN_EMAIL', 'owner@nelo.app');
        $password = (string) env('ADMIN_PASSWORD', 'password');

        Admin::updateOrCreate(
            ['email' => $email],
            [
                'name' => (string) env('ADMIN_NAME', 'Nelo Owner'),
                'password' => $password,
                'role' => Admin::OWNER,
            ],
        );

        // The password is deliberately not echoed — a terminal scrollback and
        // a CI log are both places it would outlive this command.
        $this->command->info("Admin seeded: {$email}");
    }
}
