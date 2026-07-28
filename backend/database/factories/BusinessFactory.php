<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Models\Business;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Business>
 */
class BusinessFactory extends Factory
{
    public function definition(): array
    {
        return [
            'user_id' => User::factory()->state(['active_profile' => User::PROFILE_BUSINESS]),
            'name' => fake()->company(),
            'category' => fake()->randomElement([
                'Fashion & Apparel', 'Food Products', 'Electronics', 'Logistics',
            ]),
            'tagline' => fake()->words(4, true),
            'state' => fake()->randomElement(['Lagos', 'Enugu', 'Kano', 'Rivers']),
            'lga' => fake()->randomElement(['Ikeja', 'Eti-Osa', 'Surulere', 'Yaba']),
            'verification_tier' => Business::TIER_NONE,
            'allow_business_sync' => false,
        ];
    }

    /**
     * Reload after insert so the model carries every column, exactly as one
     * loaded by a real request would. Without this, strict mode
     * (`Model::shouldBeStrict`) throws on any nullable column the definition
     * did not set — a test-only failure for production-correct code.
     */
    public function configure(): static
    {
        return $this->afterCreating(fn ($model) => $model->refresh());
    }

    public function verified(string $tier = Business::TIER_VERIFIED): static
    {
        return $this->state(fn () => [
            'verification_tier' => $tier,
            'verified_at' => now(),
        ]);
    }

    public function suspended(): static
    {
        return $this->state(fn () => [
            'suspended_at' => now(),
            'suspension_reason' => 'Testing',
        ]);
    }
}
