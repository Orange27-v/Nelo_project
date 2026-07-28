<?php

declare(strict_types=1);

namespace App\Http\Requests\Auth;

use App\Models\OtpChallenge;
use App\Support\PhoneNumber;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class RequestOtpRequest extends FormRequest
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
                // Rejected here rather than at the provider: an SMS to a
                // landline is money spent on a message nobody can read.
                fn ($attribute, $value, $fail) => PhoneNumber::isValid((string) $value)
                    ? null
                    : $fail('Enter a valid Nigerian mobile number.'),
            ],
            'purpose' => [
                'required',
                Rule::in([OtpChallenge::PURPOSE_SIGNUP, OtpChallenge::PURPOSE_LOGIN]),
            ],
        ];
    }
}
