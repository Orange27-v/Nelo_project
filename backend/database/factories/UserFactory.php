<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<User>
 */
class UserFactory extends Factory
{
    /**
     * A fully onboarded, reachable customer — the state most tests need.
     * Anything less complete is an explicit state below, so a test that cares
     * about an unfinished funnel has to say so.
     */
    public function definition(): array
    {
        return [
            'phone' => $this->phone(),
            'phone_verified_at' => now(),
            'name' => fake()->name(),
            'gender' => fake()->randomElement(['female', 'male', null]),
            'dob' => fake()->dateTimeBetween('-50 years', '-18 years'),
            'state' => fake()->randomElement(['Lagos', 'Enugu', 'Kano', 'Rivers']),
            'lga' => fake()->randomElement(['Ikeja', 'Eti-Osa', 'Surulere', 'Yaba']),
            'active_profile' => User::PROFILE_CUSTOMER,
            'allow_syncing' => true,
            'pause_earnings' => false,
            'contact_permission' => true,
            'notification_permission' => true,
            'last_active_at' => now(),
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

    /** Verified, but nothing else filled in — straight out of OTP. */
    public function unonboarded(): static
    {
        return $this->state(fn () => [
            'name' => null,
            'gender' => null,
            'dob' => null,
            'state' => null,
            'lga' => null,
            'contact_permission' => false,
            'notification_permission' => false,
        ]);
    }

    public function unverified(): static
    {
        return $this->state(fn () => ['phone_verified_at' => null]);
    }

    public function suspended(): static
    {
        return $this->state(fn () => [
            'suspended_at' => now(),
            'suspension_reason' => 'Testing',
        ]);
    }

    /** Opted out of being reached at all. */
    public function unreachable(): static
    {
        return $this->state(fn () => ['allow_syncing' => false]);
    }

    public function earningsPaused(): static
    {
        return $this->state(fn () => ['pause_earnings' => true]);
    }

    /**
     * A real Nigerian mobile prefix, because PhoneNumber refuses anything
     * else and a factory producing invalid data only works until the first
     * validation rule.
     */
    private function phone(): string
    {
        static $serial = 0;

        $prefix = fake()->randomElement(['803', '806', '703', '810', '901', '915']);

        return sprintf('+234%s%07d', $prefix, ++$serial);
    }
}
