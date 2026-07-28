<?php

declare(strict_types=1);

namespace App\Http\Requests\Onboarding;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class UpdateProfileRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'max:100'],
            'gender' => ['nullable', Rule::in(['female', 'male', 'other', 'undisclosed'])],
            // 18 is the floor: the terms are a financial agreement, and a
            // minor cannot enter one.
            'dob' => ['nullable', 'date', 'before:'.now()->subYears(18)->toDateString()],
            'bio' => ['nullable', 'string', 'max:280'],
        ];
    }

    public function messages(): array
    {
        return [
            'dob.before' => 'You must be at least 18 to earn on Nelo.',
        ];
    }
}
