<?php

declare(strict_types=1);

namespace App\Http\Requests\Business;

use Illuminate\Foundation\Http\FormRequest;

final class UpdateBusinessProfileRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'name' => ['sometimes', 'string', 'max:150'],
            'category' => ['sometimes', 'string', 'max:100'],
            'tagline' => ['sometimes', 'nullable', 'string', 'max:150'],
            'description' => ['sometimes', 'nullable', 'string', 'max:2000'],
            'email' => ['sometimes', 'nullable', 'email', 'max:150'],
            'phone' => ['sometimes', 'nullable', 'string', 'max:20'],
            'address' => ['sometimes', 'nullable', 'string', 'max:255'],
            'state' => ['sometimes', 'string', 'max:100'],
            'lga' => ['sometimes', 'string', 'max:100'],
            'working_hours' => ['sometimes', 'nullable', 'array'],
            'allow_business_sync' => ['sometimes', 'boolean'],

            // verification_tier is deliberately absent — see the controller.
        ];
    }
}
