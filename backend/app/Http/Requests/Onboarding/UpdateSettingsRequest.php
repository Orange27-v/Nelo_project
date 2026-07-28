<?php

declare(strict_types=1);

namespace App\Http\Requests\Onboarding;

use Illuminate\Foundation\Http\FormRequest;

/**
 * The customer's own reach controls.
 *
 * `sometimes` on both, so the Settings screen can flip one switch without
 * sending the other back — a payload that omitted a field and turned it off
 * would silently re-open somebody to businesses they had shut out.
 */
final class UpdateSettingsRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'allow_syncing' => ['sometimes', 'boolean'],
            'pause_earnings' => ['sometimes', 'boolean'],
        ];
    }
}
