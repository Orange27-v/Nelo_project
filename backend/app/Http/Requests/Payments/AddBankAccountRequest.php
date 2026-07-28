<?php

declare(strict_types=1);

namespace App\Http\Requests\Payments;

use Illuminate\Foundation\Http\FormRequest;

final class AddBankAccountRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'account_number' => ['required', 'string', 'digits:10'],
            'bank_code' => ['required', 'string', 'max:10'],
            'bank_name' => ['required', 'string', 'max:100'],
            // Note there is no account_name: it comes from the bank, never
            // from the customer. A typed name is how money reaches a
            // stranger's account after one transposed digit.
        ];
    }
}
