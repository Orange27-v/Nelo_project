<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Models\Business;
use App\Models\Story;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Story>
 */
class StoryFactory extends Factory
{
    public function definition(): array
    {
        return [
            'business_id' => Business::factory(),
            'kind' => Story::VIDEO,
            'caption' => fake()->sentence(6),
            'bunny_video_id' => fake()->unique()->uuid(),
            'duration_seconds' => 6,
            'status' => Story::UPLOADING,
            'moderation_status' => Story::MODERATION_PENDING,
            'plan_tier' => 'free',
        ];
    }

    public function configure(): static
    {
        return $this->afterCreating(fn ($model) => $model->refresh());
    }

    /** Encoded, approved and inside its window — visible in the feed. */
    public function live(string $planTier = 'free'): static
    {
        return $this->state(fn () => [
            'status' => Story::READY,
            'moderation_status' => Story::MODERATION_APPROVED,
            'plan_tier' => $planTier,
            'published_at' => now(),
            'expires_at' => now()->addSeconds(Story::lifetimeFor($planTier)),
        ]);
    }

    public function expired(): static
    {
        return $this->live()->state(fn () => [
            'expires_at' => now()->subMinute(),
        ]);
    }
}
