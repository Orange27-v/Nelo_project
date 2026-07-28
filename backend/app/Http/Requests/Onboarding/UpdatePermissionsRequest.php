<?php

declare(strict_types=1);

namespace App\Http\Requests\Onboarding;

use Illuminate\Foundation\Http\FormRequest;

final class UpdatePermissionsRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'contact_permission' => ['sometimes', 'boolean'],
            'notification_permission' => ['sometimes', 'boolean'],
        ];
    }
}
