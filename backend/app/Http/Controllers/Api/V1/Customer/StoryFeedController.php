<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Customer;

use App\Domain\Stories\RecordStoryView;
use App\Domain\Stories\RecordWatchProgress;
use App\Http\Controllers\Controller;
use App\Http\Requests\Stories\ReactToStoryRequest;
use App\Http\Requests\Stories\RecordWatchRequest;
use App\Models\Story;
use App\Models\StoryReaction;
use App\Services\Media\BunnyStream;
use App\Services\Media\SignedMediaUrl;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class StoryFeedController extends Controller
{
    public function __construct(
        private readonly SignedMediaUrl $signer,
        private readonly BunnyStream $stream,
    ) {}

    /**
     * The status rail.
     *
     * Same consent boundary as Discover: only businesses in the categories
     * this customer chose. A story is not a way around that.
     */
    public function index(Request $request): JsonResponse
    {
        $interests = $request->user()->interests()->pluck('interests.id');

        $stories = Story::query()
            ->live()
            ->whereHas('business', fn (Builder $q) => $q
                ->whereNull('suspended_at')
                ->whereHas('targetInterests', fn (Builder $i) => $i->whereIn('interests.id', $interests)))
            ->with('business:id,name,category,verified_at,verification_tier')
            // Pinned first — that is what pinning is sold as.
            ->orderByRaw('pinned_until IS NULL OR pinned_until < ?', [now()])
            ->orderByDesc('published_at')
            ->paginate(30);

        return response()->json(
            $stories->through(fn (Story $story) => $this->present($story))
        );
    }

    /** One story, signed for playback right now. */
    public function show(Request $request, Story $story): JsonResponse
    {
        abort_unless($story->isPlayable(), 410, 'That story has ended.');

        app(RecordStoryView::class)($story, $request->user());

        return response()->json($this->present($story->load('business')));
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
    private function present(Story $story): array
    {
        $path = $story->kind === Story::VIDEO
            ? $this->stream->playbackPath($story->bunny_video_id)
            : $story->storage_path;

        return [
            'id' => $story->id,
            'kind' => $story->kind,
            'caption' => $story->caption,
            'duration_seconds' => $story->duration_seconds,
            'media_url' => $this->signer->forStory($story, $path),
            'thumbnail_url' => $story->kind === Story::VIDEO
                ? $this->signer->forStory($story, $this->stream->thumbnailPath($story->bunny_video_id))
                : null,
            'expires_at' => $story->expires_at?->toIso8601String(),
            'is_pinned' => $story->isPinned(),
            'business' => [
                'id' => $story->business->id,
                'name' => $story->business->name,
                'category' => $story->business->category,
                'is_verified' => $story->business->isVerified(),
            ],
        ];
    }
}
