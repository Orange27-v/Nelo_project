<?php

declare(strict_types=1);

namespace App\Http\Requests\Stories;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class UploadStoryImageRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            // 8MB. This one goes through a PHP worker, so the ceiling is
            // lower than it would be for a direct upload.
            'image' => ['required', 'image', 'mimes:jpeg,jpg,png,webp', 'max:8192'],
            'caption' => ['nullable', 'string', 'max:'.config('nelo.stories.max_caption_length')],
            'duration_seconds' => ['sometimes', 'integer', 'min:3', 'max:15'],
            'plan_tier' => ['sometimes', Rule::in(array_keys(config('nelo.stories.lifetimes')))],
        ];
    }
}
