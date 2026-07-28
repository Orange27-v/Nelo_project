<?php

declare(strict_types=1);

namespace App\Http\Requests\Onboarding;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class RecordConsentRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            // The version is NOT accepted from the client — see RecordConsent.
            'document_id' => [
                'required',
                Rule::in(array_keys(config('nelo.legal_documents'))),
            ],
        ];
    }
}
