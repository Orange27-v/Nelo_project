<?php

declare(strict_types=1);

namespace App\Http\Requests\Notifications;

use App\Models\PushToken;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class RegisterPushTokenRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            // FCM registration tokens are long and have no documented maximum.
            // 512 is generous against the ~160 they actually are, and bounded
            // so a client cannot post a megabyte into an indexed column.
            'token' => ['required', 'string', 'max:512'],
            'platform' => ['required', Rule::in([PushToken::ANDROID, PushToken::IOS])],
            'device_name' => ['sometimes', 'nullable', 'string', 'max:120'],
        ];
    }
}
