<?php

declare(strict_types=1);

namespace App\Http\Requests\Business;

use Illuminate\Foundation\Http\FormRequest;

final class UpdateAudienceRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            // May be emptied. A business with no audience reaches nobody,
            // which is a legitimate thing to want while you pause spending.
            'audience' => ['present', 'array'],
            'audience.*' => ['string', 'exists:interests,slug'],
        ];
    }
}
