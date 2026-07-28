<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Models\Admin;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Admin>
 */
class AdminFactory extends Factory
{
    public function definition(): array
    {
        return [
            'name' => fake()->name(),
            'email' => fake()->unique()->safeEmail(),
            'password' => 'password',
            'role' => Admin::SUPPORT,
        ];
    }

    public function configure(): static
    {
        return $this->afterCreating(fn ($model) => $model->refresh());
    }

    public function finance(): static
    {
        return $this->state(fn () => ['role' => Admin::FINANCE]);
    }

    public function owner(): static
    {
        return $this->state(fn () => ['role' => Admin::OWNER]);
    }
}
