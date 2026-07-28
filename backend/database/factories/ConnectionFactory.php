<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Models\Business;
use App\Models\Connection;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Connection>
 */
class ConnectionFactory extends Factory
{
    public function definition(): array
    {
        return [
            'business_id' => Business::factory(),
            'user_id' => User::factory(),
            'status' => Connection::ACTIVE,
            'synced_at' => now(),
        ];
    }

    public function configure(): static
    {
        return $this->afterCreating(fn ($model) => $model->refresh());
    }
}
