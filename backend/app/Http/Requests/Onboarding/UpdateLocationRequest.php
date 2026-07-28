<?php

declare(strict_types=1);

namespace App\Http\Requests\Onboarding;

use Illuminate\Foundation\Http\FormRequest;

final class UpdateLocationRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'state' => ['required', 'string', 'max:100'],
            'lga' => ['required', 'string', 'max:100'],
        ];
    }
}
