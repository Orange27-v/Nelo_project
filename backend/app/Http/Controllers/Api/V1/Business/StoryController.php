<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Business;

use App\Domain\Stories\CreateUploadIntent;
use App\Http\Controllers\Controller;
use App\Http\Requests\Stories\CreateStoryRequest;
use App\Http\Requests\Stories\UploadStoryImageRequest;
use App\Models\Story;
use App\Services\Media\BunnyStorage;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class StoryController extends Controller
{
    /** The merchant's own stories, including ones that have ended. */
    public function index(Request $request): JsonResponse
    {
        return response()->json(
            Story::where('business_id', $request->user()->business->id)
                ->latest('id')
                ->paginate(20)
                ->through(fn (Story $story) => [
                    'id' => $story->id,
                    'kind' => $story->kind,
                    'caption' => $story->caption,
                    'status' => $story->status,
                    'moderation_status' => $story->moderation_status,
                    'plan_tier' => $story->plan_tier,
                    'published_at' => $story->published_at?->toIso8601String(),
                    'expires_at' => $story->expires_at?->toIso8601String(),
                    'is_pinned' => $story->isPinned(),
                    'views' => $story->view_count,
                    'reactions' => $story->reaction_count,
                    'shares' => $story->share_count,
                ])
        );
    }

    /**
     * Reserve a video upload.
     *
     * Returns a TUS endpoint and a signature scoped to one video for a few
     * minutes. The device uploads directly — the video never passes through
     * a PHP worker, and TUS resumes when a mobile connection drops mid-upload
     * rather than starting the 40MB again.
     */
    public function uploadIntent(CreateStoryRequest $request, CreateUploadIntent $intent): JsonResponse
    {
        ['story' => $story, 'upload' => $upload] = $intent(
            business: $request->user()->business,
            planTier: $request->string('plan_tier')->toString() ?: 'free',
            caption: $request->string('caption')->toString() ?: null,
        );

        return response()->json([
            'story_id' => $story->id,
            'upload' => $upload,
            // Nothing is live yet. Bunny's webhook says when encoding is done,
            // and moderation still has to pass after that.
            'status' => $story->status,
        ], 201);
    }

    /**
     * An image story.
     *
     * Proxied rather than uploaded directly, because Bunny Storage has no
     * per-object presigned upload — only a zone-wide password, which no
     * mobile client should ever hold. Images are small enough that this is a
     * fair trade; video is not, which is why it takes the other path.
     */
    public function uploadImage(UploadStoryImageRequest $request, BunnyStorage $storage): JsonResponse
    {
        $business = $request->user()->business;
        $planTier = $request->string('plan_tier')->toString() ?: 'free';

        $path = $storage->put($request->file('image'), "stories/{$business->id}");

        $story = Story::create([
            'business_id' => $business->id,
            'kind' => Story::IMAGE,
            'caption' => $request->string('caption')->toString() ?: null,
            'storage_path' => $path,
            'duration_seconds' => (int) $request->integer('duration_seconds', 5),
            // No encoding step for an image, so it is ready immediately — but
            // still unpublished until moderation clears it.
            'status' => Story::READY,
            'moderation_status' => Story::MODERATION_PENDING,
            'plan_tier' => $planTier,
            'published_at' => now(),
            'expires_at' => now()->addSeconds(Story::lifetimeFor($planTier)),
        ]);

        return response()->json(['story_id' => $story->id, 'status' => $story->status], 201);
    }

    public function destroy(Request $request, Story $story): JsonResponse
    {
        abort_unless($story->business_id === $request->user()->business->id, 403);

        // Taken down, not deleted: the record of what was posted has to
        // survive the removal.
        $story->forceFill(['status' => Story::EXPIRED, 'expires_at' => now()])->save();

        return response()->json(status: 204);
    }
}
