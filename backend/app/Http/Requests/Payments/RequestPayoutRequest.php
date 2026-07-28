<?php

declare(strict_types=1);

namespace App\Http\Requests\Payments;

use Illuminate\Foundation\Http\FormRequest;

final class RequestPayoutRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            // Kobo, so nothing can arrive as a float and be rounded on the
            // way in. The bounds themselves live in RequestPayout, where they
            // hold however the endpoint is reached.
            'amount_kobo' => ['required', 'integer', 'min:1'],
            'bank_account_id' => ['required', 'integer', 'exists:bank_accounts,id'],
        ];
    }
}
