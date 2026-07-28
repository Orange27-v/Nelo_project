<?php

declare(strict_types=1);

namespace App\Http\Requests\Sync;

use Illuminate\Foundation\Http\FormRequest;

final class SearchLeadsRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'state' => ['sometimes', 'string', 'max:100'],
            'lga' => ['sometimes', 'string', 'max:100'],
            'interests' => ['sometimes', 'array'],
            'interests.*' => ['string', 'exists:interests,slug'],
            'active_within_days' => ['sometimes', 'integer', 'min:1', 'max:365'],
            'search' => ['sometimes', 'string', 'max:100'],
            'per_page' => ['sometimes', 'integer', 'min:1', 'max:50'],
        ];
    }
}
