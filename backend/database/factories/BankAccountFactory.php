<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Models\BankAccount;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<BankAccount>
 */
class BankAccountFactory extends Factory
{
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'account_name' => fake()->name(),
            'account_number' => (string) fake()->numerify('##########'),
            'bank_name' => fake()->randomElement(['GTBank', 'Access Bank', 'Zenith Bank']),
            'bank_code' => (string) fake()->numerify('###'),
            'is_default' => true,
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

    /** Resolved against the bank and registered at Paystack — payable. */
    public function payable(): static
    {
        return $this->state(fn () => [
            'resolved_at' => now(),
            'paystack_recipient_code' => 'RCP_'.fake()->unique()->lexify('??????????'),
        ]);
    }
}
