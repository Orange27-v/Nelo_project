<?php

declare(strict_types=1);

use App\Models\OtpChallenge;
use App\Models\User;
use App\Services\Messaging\OtpChannel;
use App\Support\PhoneNumber;
use Illuminate\Support\Facades\Hash;

beforeEach(function () {
    // Captures the code instead of sending it, so the tests can read what a
    // customer would have received.
    $this->sent = collect();

    $this->app->bind(OtpChannel::class, fn () => new class($this->sent) implements OtpChannel
    {
        public function __construct(private $sent) {}

        public function send(PhoneNumber $to, string $code, string $message): string
        {
            $this->sent->push([
                'to' => (string) $to,
                'code' => $code,
                'message' => $message,
            ]);

            return 'whatsapp';
        }
    });
});

function codeFrom(string $message): string
{
    preg_match('/\b(\d{6})\b/', $message, $matches);

    return $matches[1];
}

describe('requesting a code', function () {
    it('sends one and does not reveal it in the response', function () {
        $response = $this->postJson('/api/v1/auth/otp/request', [
            'phone' => '08031234567',
            'purpose' => 'signup',
        ]);

        $response->assertAccepted()
            ->assertJsonPath('sent_to', '+234 80•• ••• 4567')
            ->assertJsonMissingPath('code');

        expect($this->sent)->toHaveCount(1)
            ->and($this->sent->first()['to'])->toBe('+2348031234567');
    });

    it('never stores the code in plaintext', function () {
        $this->postJson('/api/v1/auth/otp/request', [
            'phone' => '08031234567',
            'purpose' => 'signup',
        ]);

        $challenge = OtpChallenge::sole();
        $code = codeFrom($this->sent->first()['message']);

        expect($challenge->code_hash)->not->toBe($code)
            ->and(Hash::check($code, $challenge->code_hash))->toBeTrue();
    });

    it('treats every spelling of a number as the same account', function (string $input) {
        $this->postJson('/api/v1/auth/otp/request', [
            'phone' => $input,
            'purpose' => 'signup',
        ])->assertAccepted();

        expect(OtpChallenge::sole()->phone)->toBe('+2348031234567');
    })->with([
        '08031234567',
        '+2348031234567',
        '2348031234567',
        '+234 803 123 4567',
        '0803-123-4567',
    ]);

    it('refuses a number no code could reach', function (string $input) {
        $this->postJson('/api/v1/auth/otp/request', [
            'phone' => $input,
            'purpose' => 'signup',
        ])->assertStatus(422);

        expect($this->sent)->toBeEmpty();
    })->with([
        '0123456789',      // landline prefix
        '080312345',       // too short
        '080312345678',    // too long
        'not a number',
    ]);

    it('sends a customer already registered to sign in instead', function () {
        User::factory()->create(['phone' => '+2348031234567']);

        $this->postJson('/api/v1/auth/otp/request', [
            'phone' => '08031234567',
            'purpose' => 'signup',
        ])->assertStatus(409)->assertJsonPath('error', 'phone_already_registered');

        expect($this->sent)->toBeEmpty();
    });

    it('sends an unknown number to sign up instead', function () {
        $this->postJson('/api/v1/auth/otp/request', [
            'phone' => '08031234567',
            'purpose' => 'login',
        ])->assertStatus(404)->assertJsonPath('error', 'phone_not_registered');

        expect($this->sent)->toBeEmpty();
    });
});

describe('resend limits', function () {
    it('holds a resend to the cooldown', function () {
        $payload = ['phone' => '08031234567', 'purpose' => 'signup'];

        $this->postJson('/api/v1/auth/otp/request', $payload)->assertAccepted();

        $this->postJson('/api/v1/auth/otp/request', $payload)
            ->assertStatus(429)
            ->assertJsonPath('error', 'resend_too_soon');

        expect($this->sent)->toHaveCount(1);
    });

    it('allows one after the cooldown, and does not reset the send budget', function () {
        $payload = ['phone' => '08031234567', 'purpose' => 'signup'];

        $this->postJson('/api/v1/auth/otp/request', $payload);

        $this->travel(config('nelo.otp.resend_cooldown_seconds') + 1)->seconds();

        $this->postJson('/api/v1/auth/otp/request', $payload)->assertAccepted();

        expect(OtpChallenge::sole()->sends)->toBe(2)
            ->and($this->sent)->toHaveCount(2);
    });

    it('stops sending after the hourly budget is spent', function () {
        $payload = ['phone' => '08031234567', 'purpose' => 'signup'];
        $max = (int) config('nelo.otp.max_sends_per_hour');

        for ($i = 0; $i < $max; $i++) {
            $this->postJson('/api/v1/auth/otp/request', $payload)->assertAccepted();
            $this->travel(config('nelo.otp.resend_cooldown_seconds') + 1)->seconds();
        }

        $this->postJson('/api/v1/auth/otp/request', $payload)
            ->assertStatus(429)
            ->assertJsonPath('error', 'too_many_sends');

        // The budget is what protects the SMS bill, so it must be exact.
        expect($this->sent)->toHaveCount($max);
    });
});

describe('verifying a code', function () {
    function requestCode(string $phone = '08031234567', string $purpose = 'signup'): string
    {
        test()->postJson('/api/v1/auth/otp/request', compact('phone', 'purpose'));

        return codeFrom(test()->sent->last()['message']);
    }

    it('creates the account on a correct code', function () {
        $code = requestCode();

        $response = $this->postJson('/api/v1/auth/otp/verify', [
            'phone' => '08031234567',
            'code' => $code,
        ]);

        $response->assertCreated()
            ->assertJsonPath('profile', 'customer')
            // A brand new account has nothing filled in, so the server tells
            // the app where the funnel resumes rather than the app guessing.
            ->assertJsonPath('next_step', 'location')
            ->assertJsonStructure(['token', 'user' => ['id', 'phone']]);

        $user = User::sole();

        expect($user->phone)->toBe('+2348031234567')
            ->and($user->phone_verified_at)->not->toBeNull();
    });

    it('signs an existing account in rather than creating a second', function () {
        $user = User::factory()->create(['phone' => '+2348031234567']);
        $code = requestCode(purpose: 'login');

        $this->postJson('/api/v1/auth/otp/verify', [
            'phone' => '08031234567',
            'code' => $code,
        ])->assertOk()->assertJsonPath('user.id', $user->id);

        expect(User::count())->toBe(1);
    });

    it('rejects a wrong code and says how many tries are left', function () {
        requestCode();

        $this->postJson('/api/v1/auth/otp/verify', [
            'phone' => '08031234567',
            'code' => '000000',
        ])->assertStatus(422)
            ->assertJsonPath('error', 'invalid_code')
            ->assertJsonPath('attempts_left', config('nelo.otp.max_attempts') - 1);

        expect(User::count())->toBe(0);
    });

    it('locks the challenge after too many wrong codes', function () {
        $code = requestCode();
        $max = (int) config('nelo.otp.max_attempts');

        for ($i = 0; $i < $max; $i++) {
            $this->postJson('/api/v1/auth/otp/verify', [
                'phone' => '08031234567',
                'code' => '000000',
            ]);
        }

        // Even the right code is refused once locked — otherwise the cap is
        // only a speed bump for someone guessing.
        $this->postJson('/api/v1/auth/otp/verify', [
            'phone' => '08031234567',
            'code' => $code,
        ])->assertStatus(423)->assertJsonPath('error', 'challenge_locked');

        expect(User::count())->toBe(0);
    });

    it('refuses an expired code', function () {
        $code = requestCode();

        $this->travel(config('nelo.otp.ttl_seconds') + 1)->seconds();

        $this->postJson('/api/v1/auth/otp/verify', [
            'phone' => '08031234567',
            'code' => $code,
        ])->assertStatus(410)->assertJsonPath('error', 'code_expired');
    });

    it('burns the code, so it cannot be replayed', function () {
        $code = requestCode();

        $this->postJson('/api/v1/auth/otp/verify', [
            'phone' => '08031234567',
            'code' => $code,
        ])->assertCreated();

        $this->postJson('/api/v1/auth/otp/verify', [
            'phone' => '08031234567',
            'code' => $code,
        ])->assertStatus(404)->assertJsonPath('error', 'no_challenge');
    });

    it('will not verify without a challenge', function () {
        $this->postJson('/api/v1/auth/otp/verify', [
            'phone' => '08031234567',
            'code' => '123456',
        ])->assertStatus(404)->assertJsonPath('error', 'no_challenge');
    });
});

it('lets nobody past the door without a token', function () {
    $this->putJson('/api/v1/customer/location', ['state' => 'Lagos', 'lga' => 'Ikeja'])
        ->assertUnauthorized();

    $this->getJson('/api/v1/session')->assertUnauthorized();
});
