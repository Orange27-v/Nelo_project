<?php

declare(strict_types=1);

namespace App\Http\Requests\Sync;

use Illuminate\Foundation\Http\FormRequest;

final class StartSyncRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'business_id' => ['required', 'integer', 'exists:businesses,id'],

            /*
             * Where the customer was when they tapped sync.
             *
             * Optional, and only ever a story: it is what makes "syncs that
             * came from this story" a measurement rather than a guess, which
             * is the number a merchant needs to decide whether posting is
             * worth it. Unverified on purpose — a customer claiming the wrong
             * story can only misattribute credit within one business, and
             * checking ownership on every sync would cost a query to prevent
             * nothing worth preventing.
             */
            'story_id' => ['sometimes', 'integer', 'exists:stories,id'],
        ];
    }
}
