<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Banner;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\UploadedFile;
use Illuminate\Validation\Rule;

/**
 * Managing the home-screen carousel.
 *
 * Admin-only, and deliberately so: this is the one surface in the product that
 * puts an image in front of every customer, which makes it the one worth
 * guarding hardest. Uploads are checked by MIME type and extension rather than
 * by the filename the browser sent, and are stored under a generated name — a
 * caller does not get to choose where their file lands.
 */
final class BannerController extends Controller
{
    /** What the carousel can actually display. */
    private const MIME_TYPES = ['image/jpeg', 'image/png', 'image/webp'];

    private const EXTENSIONS = ['jpg', 'jpeg', 'png', 'webp'];

    /** 4 MB. A home-screen banner has no business being larger. */
    private const MAX_KILOBYTES = 4096;

    public function index(): JsonResponse
    {
        return response()->json([
            'data' => Banner::query()
                ->orderBy('position')
                ->orderBy('id')
                ->get()
                ->map(fn (Banner $banner) => $this->present($banner))
                ->all(),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'title' => ['required', 'string', 'max:120'],
            'image' => [
                'required',
                'file',
                'image',
                Rule::file()
                    ->types(self::EXTENSIONS)
                    ->max(self::MAX_KILOBYTES),
            ],
            'link_url' => ['nullable', 'url', 'max:2048'],
            'position' => ['nullable', 'integer', 'min:0', 'max:1000'],
            'is_active' => ['nullable', 'boolean'],
            'starts_at' => ['nullable', 'date'],
            'ends_at' => ['nullable', 'date', 'after:starts_at'],
        ]);

        /** @var UploadedFile $image */
        $image = $request->file('image');

        $this->guardMimeType($image);

        $banner = Banner::create([
            'title' => $data['title'],
            'image_path' => $image->store(Banner::DIRECTORY, 'public'),
            'link_url' => $data['link_url'] ?? null,
            'position' => $data['position'] ?? 0,
            'is_active' => $data['is_active'] ?? true,
            'starts_at' => $data['starts_at'] ?? null,
            'ends_at' => $data['ends_at'] ?? null,
        ]);

        return response()->json(['data' => $this->present($banner)], 201);
    }

    public function update(Request $request, Banner $banner): JsonResponse
    {
        $data = $request->validate([
            'title' => ['sometimes', 'string', 'max:120'],
            'image' => [
                'sometimes',
                'file',
                'image',
                Rule::file()
                    ->types(self::EXTENSIONS)
                    ->max(self::MAX_KILOBYTES),
            ],
            'link_url' => ['nullable', 'url', 'max:2048'],
            'position' => ['sometimes', 'integer', 'min:0', 'max:1000'],
            'is_active' => ['sometimes', 'boolean'],
            'starts_at' => ['nullable', 'date'],
            'ends_at' => ['nullable', 'date', 'after:starts_at'],
        ]);

        if ($request->hasFile('image')) {
            /** @var UploadedFile $image */
            $image = $request->file('image');

            $this->guardMimeType($image);

            // Replaced, not accumulated: an unreferenced file nobody can see
            // is still somebody's data sitting on a disk.
            $banner->deleteImage();

            $data['image'] = null;
            $banner->image_path = $image->store(Banner::DIRECTORY, 'public');
        }

        unset($data['image']);

        $banner->fill($data)->save();

        return response()->json(['data' => $this->present($banner->fresh())]);
    }

    public function destroy(Banner $banner): JsonResponse
    {
        $banner->deleteImage();
        $banner->delete();

        return response()->json(status: 204);
    }

    /**
     * Check what the file *is*, not what it claims to be.
     *
     * `image` and the extension rule both read the client's word for it. This
     * reads the bytes, so a script renamed to .jpg is refused before it is
     * ever written to a disk the web server serves.
     */
    private function guardMimeType(UploadedFile $image): void
    {
        if (! in_array((string) $image->getMimeType(), self::MIME_TYPES, true)) {
            abort(422, 'That file is not a JPEG, PNG or WebP image.');
        }
    }

    /** @return array<string, mixed> */
    private function present(Banner $banner): array
    {
        return [
            'id' => $banner->id,
            'title' => $banner->title,
            'image_path' => $banner->imagePath(),
            'link_url' => $banner->link_url,
            'position' => $banner->position,
            'is_active' => $banner->is_active,
            'starts_at' => $banner->starts_at?->toIso8601String(),
            'ends_at' => $banner->ends_at?->toIso8601String(),
        ];
    }
}
