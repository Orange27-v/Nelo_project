<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Customer;

use App\Domain\Stories\BuildRecommendedFeed;
use App\Domain\Stories\ClaimStoryReward;
use App\Domain\Stories\RecordStoryView;
use App\Domain\Stories\RecordWatchProgress;
use App\Http\Controllers\Controller;
use App\Http\Requests\Stories\ReactToStoryRequest;
use App\Http\Requests\Stories\RecordWatchRequest;
use App\Models\Story;
use App\Models\StoryReaction;
use App\Models\StoryViewReward;
use App\Services\Media\BunnyStream;
use App\Services\Media\CloudflareStream;
use App\Services\Media\SignedMediaUrl;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class StoryFeedController extends Controller
{
    public function __construct(
        private readonly SignedMediaUrl $signer,
        private readonly CloudflareStream $cloudflare,
        private readonly BunnyStream $bunny,
    ) {}

    /**
     * The status rail.
     *
     * Ranked using the multi-factor recommendation algorithm from algotithm.md:
     * Category match, recency decay, advertiser tier, and historical completion.
     */
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();

        $claimedStoryIds = StoryViewReward::where('story_view_rewards.user_id', $user->id)
            ->join('story_views', 'story_views.id', '=', 'story_view_rewards.story_view_id')
            ->pluck('story_views.story_id')
            ->all();

        $stories = app(BuildRecommendedFeed::class)($user, perPage: 30);

        return response()->json(
            $stories->through(fn (Story $story) => $this->present(
                $story,
                in_array($story->id, $claimedStoryIds, true),
            ))
        );
    }

    /** One story, signed for playback right now. */
    public function show(Request $request, Story $story): JsonResponse
    {
        abort_unless($story->isPlayable(), 410, 'That story has ended.');

        app(RecordStoryView::class)($story, $request->user());

        $hasClaimed = StoryViewReward::where('user_id', $request->user()->id)
            ->whereHas('view', fn (Builder $v) => $v->where('story_id', $story->id))
            ->exists();

        return response()->json($this->present($story->load(['business', 'campaign']), $hasClaimed));
    }

    /**
     * How much of the story has been watched so far.
     *
     * Answers what the viewer has been credited with and what they still need,
     * rather than echoing what they sent — the server clamps the figure, and a
     * client that believes it watched more than it is credited for should be
     * showing the server's number.
     */
    public function watch(RecordWatchRequest $request, Story $story): JsonResponse
    {
        abort_unless($story->isPlayable(), 410, 'That story has ended.');

        $view = app(RecordWatchProgress::class)(
            $story,
            $request->user(),
            $request->integer('watched_seconds'),
        );

        return response()->json([
            'watched_seconds' => $view->watched_seconds,
            'qualified' => $view->hasQualified(),
        ], 202);
    }

    /**
     * Explicit claim for a qualified story view reward.
     *
     * Once a viewer completes the required watch duration, this commits the spend
     * from the active campaign budget and creates a pending reward for the viewer.
     */
    public function claim(Request $request, Story $story): JsonResponse
    {
        abort_unless($story->isPlayable(), 410, 'That story has ended.');

        $fingerprint = $request->header('X-Device-Fingerprint');
        $isPhysicalHeader = $request->header('X-Device-Is-Physical');
        $isPhysical = true;
        if ($isPhysicalHeader !== null && ($isPhysicalHeader === '0' || strtolower($isPhysicalHeader) === 'false')) {
            $isPhysical = false;
        }

        $platform = $request->header('X-Device-Platform', 'android');
        $deviceModel = $request->header('X-Device-Model');

        $result = app(ClaimStoryReward::class)(
            $story,
            $request->user(),
            is_string($fingerprint) && $fingerprint !== '' ? $fingerprint : null,
            $isPhysical,
            $platform !== '' ? $platform : 'android',
            is_string($deviceModel) && $deviceModel !== '' ? $deviceModel : null,
        );

        return match ($result->status) {
            'success' => response()->json([
                'success' => true,
                'reward_kobo' => $result->reward->amount_kobo,
                'status' => $result->reward->status->value,
                'clears_at' => $result->reward->clears_at->toIso8601String(),
            ], 200),
            'emulator_blocked' => response()->json([
                'success' => false,
                'message' => $result->message,
            ], 403),
            'multi_account_blocked' => response()->json([
                'success' => false,
                'message' => $result->message,
            ], 403),
            'already_claimed' => response()->json([
                'success' => false,
                'message' => $result->message,
            ], 409),
            'not_qualified' => response()->json([
                'success' => false,
                'message' => $result->message,
            ], 422),
            'exhausted' => response()->json([
                'success' => false,
                'message' => $result->message,
            ], 410),
            'cap_reached' => response()->json([
                'success' => false,
                'message' => $result->message,
            ], 429),
            default => response()->json([
                'success' => false,
                'message' => $result->message ?? 'Rewards are currently unavailable for this story.',
            ], 400),
        };
    }

    public function react(ReactToStoryRequest $request, Story $story): JsonResponse
    {
        abort_unless($story->isPlayable(), 410);

        $reaction = StoryReaction::updateOrCreate(
            ['story_id' => $story->id, 'user_id' => $request->user()->id],
            ['emoji' => $request->string('emoji')->toString()],
        );

        if ($reaction->wasRecentlyCreated) {
            $story->increment('reaction_count');
        }

        return response()->json(['emoji' => $reaction->emoji], 202);
    }

    public function share(Request $request, Story $story): JsonResponse
    {
        abort_unless($story->isPlayable(), 410);

        $story->increment('share_count');

        return response()->json(status: 202);
    }

    /**
     * A story with URLs that expire when it does.
     *
     * The URL is minted per request rather than stored, so a link kept from a
     * story that has since ended is worthless — which is what makes a one-hour
     * story genuinely one hour rather than one hour of being listed.
     */
    private function present(Story $story, bool $hasClaimed = false): array
    {
        $useCloudflare = (string) config('services.cloudflare.stream.account_id') !== '';
        $stream = $useCloudflare ? $this->cloudflare : $this->bunny;

        $path = $story->kind === Story::VIDEO
            ? $stream->playbackPath((string) $story->bunny_video_id)
            : (string) $story->storage_path;

        $campaign = $story->campaign;
        $isEligible = $campaign !== null && $campaign->isRunning();

        $host = ($story->kind === Story::VIDEO && $useCloudflare)
            ? $this->cloudflare->subdomain()
            : null;

        return [
            'id' => $story->id,
            'kind' => $story->kind,
            'caption' => $story->caption,
            'duration_seconds' => $story->duration_seconds,
            'media_url' => $this->signer->forStory($story, $path, $host),
            'thumbnail_url' => $story->kind === Story::VIDEO
                ? $this->signer->forStory($story, $stream->thumbnailPath((string) $story->bunny_video_id), $host)
                : null,
            'expires_at' => $story->expires_at?->toIso8601String(),
            'is_pinned' => $story->isPinned(),
            'reward' => [
                'has_reward' => $isEligible,
                'already_claimed' => $hasClaimed,
                'amount_kobo' => $isEligible ? $campaign->reward_kobo : 0,
            ],
            'business' => [
                'id' => $story->business->id,
                'name' => $story->business->name,
                'category' => $story->business->category,
                'is_verified' => $story->business->isVerified(),
            ],
        ];
    }
}
