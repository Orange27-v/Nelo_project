<?php

declare(strict_types=1);

namespace App\Http\Requests\Payments;

use Illuminate\Foundation\Http\FormRequest;

final class TopUpRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            // ₦100 floor: below that the gateway fee is most of the payment.
            'amount_kobo' => ['required', 'integer', 'min:10000', 'max:100000000'],
        ];
    }
}
