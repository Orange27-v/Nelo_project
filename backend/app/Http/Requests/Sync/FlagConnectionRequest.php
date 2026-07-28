<?php

declare(strict_types=1);

namespace App\Http\Requests\Sync;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class FlagConnectionRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            // The reasons FlagReasonSheet offers on the client. A closed list
            // so the review queue can be filtered and counted.
            'reason' => ['required', Rule::in([
                'inappropriate_behaviour',
                'fraudulent_activity',
                'spam',
                'inaccurate_information',
                'other',
            ])],
            'detail' => ['nullable', 'string', 'max:1000'],
        ];
    }
}
