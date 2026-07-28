<?php

declare(strict_types=1);

namespace App\Http\Requests\Onboarding;

use Illuminate\Foundation\Http\FormRequest;

final class UpdateInterestsRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            // At least one, or the account is unreachable by every business
            // and the customer can never earn anything.
            'interests' => ['required', 'array', 'min:1'],
            'interests.*' => ['string', 'exists:interests,slug'],
        ];
    }
}
