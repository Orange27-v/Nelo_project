<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Models\Business;
use App\Models\SyncRequest;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<SyncRequest>
 */
class SyncRequestFactory extends Factory
{
    public function definition(): array
    {
        return [
            'business_id' => Business::factory(),
            'user_id' => User::factory(),
            'initiator' => SyncRequest::FROM_BUSINESS,
            'opens_reward' => true,
            'status' => SyncRequest::PENDING,
            'requested_at' => now(),
        ];
    }

    public function configure(): static
    {
        return $this->afterCreating(fn ($model) => $model->refresh());
    }

    public function fromCustomer(): static
    {
        return $this->state(fn () => ['initiator' => SyncRequest::FROM_CUSTOMER]);
    }
}
