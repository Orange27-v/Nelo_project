<?php

declare(strict_types=1);

namespace App\Http\Requests\Stories;

use Illuminate\Foundation\Http\FormRequest;

final class ReactToStoryRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            // The client offers a rail plus a picker, so the value is open —
            // but bounded, because an unbounded string in a display field is
            // an invitation.
            'emoji' => ['required', 'string', 'max:16'],
        ];
    }
}
