<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Models\OtpChallenge;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Facades\Hash;

/**
 * @extends Factory<OtpChallenge>
 */
class OtpChallengeFactory extends Factory
{
    public function definition(): array
    {
        return [
            'phone' => '+2348030000001',
            'purpose' => OtpChallenge::PURPOSE_SIGNUP,
            'code_hash' => Hash::make('123456'),
            'attempts' => 0,
            'sends' => 1,
            'last_sent_at' => now(),
            'expires_at' => now()->addSeconds((int) config('nelo.otp.ttl_seconds')),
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

    public function expired(): static
    {
        return $this->state(fn () => ['expires_at' => now()->subMinute()]);
    }

    public function locked(): static
    {
        return $this->state(fn () => ['locked_at' => now()]);
    }
}
