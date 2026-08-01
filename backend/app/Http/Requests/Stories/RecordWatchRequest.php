<?php

declare(strict_types=1);

namespace App\Http\Requests\Stories;

use Illuminate\Foundation\Http\FormRequest;

final class RecordWatchRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            /*
             * Cumulative seconds watched, not a delta.
             *
             * The bound is the longest video anybody may publish. It is not the
             * real check — the action clamps against the story's own length and
             * against how long the viewer has actually had it open — but it
             * keeps an absurd number out of the integer column.
             */
            'watched_seconds' => [
                'required',
                'integer',
                'min:0',
                'max:'.(int) config('nelo.stories.max_duration_seconds'),
            ],
        ];
    }
}
