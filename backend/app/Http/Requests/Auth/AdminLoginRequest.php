<?php

declare(strict_types=1);

namespace App\Http\Requests\Auth;

use Illuminate\Foundation\Http\FormRequest;

final class AdminLoginRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Deliberately loose.
     *
     * `email` rather than `email:rfc,dns` and no password complexity rule:
     * this validates the *shape of a login attempt*, not the quality of a
     * credential. A stricter rule here only tells someone probing the endpoint
     * which of their guesses was malformed, and the answer to every bad
     * attempt should be the same answer.
     */
    public function rules(): array
    {
        return [
            'email' => ['required', 'string', 'email', 'max:255'],
            'password' => ['required', 'string', 'max:255'],
        ];
    }
}
