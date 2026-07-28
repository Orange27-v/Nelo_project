<?php

declare(strict_types=1);

namespace App\Http\Requests\Stories;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class CreateStoryRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'caption' => ['nullable', 'string', 'max:'.config('nelo.stories.max_caption_length')],
            // Which plan pays for it, and therefore how long it runs. Whether
            // the merchant is entitled to the tier is checked in the action,
            // not here.
            'plan_tier' => ['sometimes', Rule::in(array_keys(config('nelo.stories.lifetimes')))],
        ];
    }
}
