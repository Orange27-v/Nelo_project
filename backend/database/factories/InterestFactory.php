<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Models\Interest;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Interest>
 */
class InterestFactory extends Factory
{
    public function definition(): array
    {
        $name = fake()->unique()->words(2, true);

        return [
            'slug' => str($name)->slug()->toString(),
            'name' => str($name)->title()->toString(),
            'group' => 'Testing',
            'position' => 0,
            'is_active' => true,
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
}
