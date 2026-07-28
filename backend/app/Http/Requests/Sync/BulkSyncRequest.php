<?php

declare(strict_types=1);

namespace App\Http\Requests\Sync;

use Illuminate\Foundation\Http\FormRequest;

final class BulkSyncRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            // Capped: a merchant reaching a hundred people in one press is a
            // campaign, and doc.md:1928 asks for rate limits with a visible
            // reason rather than a silent failure.
            'user_ids' => ['required', 'array', 'min:1', 'max:100'],
            'user_ids.*' => ['integer', 'exists:users,id'],
        ];
    }
}
