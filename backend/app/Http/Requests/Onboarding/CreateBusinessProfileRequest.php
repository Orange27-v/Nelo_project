<?php

declare(strict_types=1);

namespace App\Http\Requests\Onboarding;

use Illuminate\Foundation\Http\FormRequest;

final class CreateBusinessProfileRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'max:150'],
            'category' => ['required', 'string', 'max:100'],
            'tagline' => ['nullable', 'string', 'max:150'],
            'description' => ['nullable', 'string', 'max:2000'],
            'email' => ['nullable', 'email', 'max:150'],
            'phone' => ['nullable', 'string', 'max:20'],
            'address' => ['nullable', 'string', 'max:255'],
            'state' => ['required', 'string', 'max:100'],
            'lga' => ['required', 'string', 'max:100'],

            // Who the merchant wants to reach. Optional at signup — the
            // audience screen can be revisited — but a business with no
            // audience reaches nobody, which is the honest default.
            'audience' => ['sometimes', 'array'],
            'audience.*' => ['string', 'exists:interests,slug'],

            'device_name' => ['sometimes', 'string', 'max:100'],
        ];
    }
}
