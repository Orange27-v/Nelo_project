<?php

declare(strict_types=1);

namespace App\Http\Requests\Auth;

use App\Models\User;
use App\Support\PhoneNumber;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class VerifyOtpRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'phone' => [
                'required',
                'string',
                fn ($attribute, $value, $fail) => PhoneNumber::isValid((string) $value)
                    ? null
                    : $fail('Enter a valid Nigerian mobile number.'),
            ],
            'code' => [
                'required',
                'string',
                'digits:'.config('nelo.otp.length'),
            ],
            'profile' => ['sometimes', Rule::in([
                User::PROFILE_CUSTOMER,
                User::PROFILE_BUSINESS,
            ])],
            'device_name' => ['sometimes', 'string', 'max:100'],
        ];
    }
}
