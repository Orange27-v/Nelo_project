<?php

declare(strict_types=1);

use App\Models\OtpChallenge;
use App\Services\Messaging\DeliveryFailed;
use App\Services\Messaging\TermiiChannel;
use App\Support\PhoneNumber;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;

const TERMII_URL = 'https://api.ng.termii.com';
const SEND_ENDPOINT = TERMII_URL.'/api/sms/send';

function termii(bool $whatsapp = true): TermiiChannel
{
    return new TermiiChannel(
        apiKey: 'test-key',
        baseUrl: TERMII_URL,
        whatsappSenderId: 'NeloWA',
        smsSenderId: 'Nelo',
        whatsappEnabled: $whatsapp,
    );
}

function accepted(): array
{
    return ['code' => 'ok', 'message_id' => '30175440544590838', 'message' => 'Successfully Sent'];
}

$phone = fn () => PhoneNumber::parse('08031234567');

it('sends the bare code over WhatsApp, not the whole sentence', function () use ($phone) {
    Http::fake([SEND_ENDPOINT => Http::response(accepted())]);

    expect(termii()->send($phone(), '123456', 'A whole sentence with 123456 in it.'))
        ->toBe('whatsapp');

    Http::assertSent(function (Request $request) {
        // Termii renders the code into an approved WhatsApp template on their
        // side, so `sms` carries the code alone — a sentence here would be
        // rejected for exceeding the 4-6 character limit.
        return $request['channel'] === 'whatsapp_otp'
            && $request['sms'] === '123456'
            && $request['from'] === 'NeloWA'
            && $request['type'] === 'plain';
    });
});

it('strips the plus, because Termii wants a bare international number', function () use ($phone) {
    Http::fake([SEND_ENDPOINT => Http::response(accepted())]);

    termii()->send($phone(), '123456', 'message');

    Http::assertSent(fn (Request $r) => $r['to'] === '2348031234567');
});

it('falls back to SMS when WhatsApp will not deliver', function () use ($phone) {
    // A number with no WhatsApp account is an ordinary customer, not an error.
    Http::fakeSequence(SEND_ENDPOINT)
        ->push(['code' => 'error', 'message' => 'Recipient has no WhatsApp'], 200)
        ->push(accepted(), 200);

    expect(termii()->send($phone(), '123456', 'Your code is 123456'))->toBe('sms');

    Http::assertSentCount(2);

    Http::assertSent(function (Request $request) {
        // The SMS carries the full sentence, and rides the DND route: a
        // verification code is transactional, and `generic` is blocklisted
        // for a large share of Nigerian subscribers.
        return $request['channel'] === 'dnd'
            && $request['sms'] === 'Your code is 123456'
            && $request['from'] === 'Nelo';
    });
});

it('treats a 200 carrying an error body as a failure', function () use ($phone) {
    // Termii answers 200 with an error payload on a rejected send, so the
    // status code alone proves nothing.
    Http::fake([SEND_ENDPOINT => Http::response(['code' => 'error', 'message' => 'Insufficient balance'])]);

    expect(fn () => termii(whatsapp: false)->send($phone(), '123456', 'message'))
        ->toThrow(DeliveryFailed::class);
});

it('treats a 200 with no message id as a failure', function () use ($phone) {
    Http::fake([SEND_ENDPOINT => Http::response(['code' => 'ok'])]);

    expect(fn () => termii(whatsapp: false)->send($phone(), '123456', 'message'))
        ->toThrow(DeliveryFailed::class);
});

it('gives up only when both channels fail, and says why', function () use ($phone) {
    Http::fake([SEND_ENDPOINT => Http::response(['code' => 'error', 'message' => 'Insufficient balance'])]);

    try {
        termii()->send($phone(), '123456', 'message');
        $this->fail('expected DeliveryFailed');
    } catch (DeliveryFailed $e) {
        expect($e->attempts)->toHaveKeys(['whatsapp', 'sms'])
            ->and($e->attempts['whatsapp'])->toContain('Insufficient balance');
    }
});

it('skips WhatsApp entirely when the account has not had it enabled', function () use ($phone) {
    // The endpoint is off by default at Termii. Attempting it anyway costs a
    // round trip on every single signup.
    Http::fake([SEND_ENDPOINT => Http::response(accepted())]);

    expect(termii(whatsapp: false)->send($phone(), '123456', 'message'))->toBe('sms');

    Http::assertSentCount(1);
    Http::assertSent(fn (Request $r) => $r['channel'] === 'dnd');
});

it('reports the failure as upstream rather than as a bug', function () {
    $response = (new DeliveryFailed(['sms' => 'nope']))->render(request());

    expect($response->getStatusCode())->toBe(502)
        ->and($response->getData(true)['error'])->toBe('delivery_failed');
});

it('produces a code Termii will actually carry', function () {
    // Termii's WhatsApp OTP field accepts 4-6 numeric characters. A longer
    // code could never be delivered on the primary channel.
    expect(config('nelo.otp.length'))->toBeGreaterThanOrEqual(4)
        ->and(config('nelo.otp.length'))->toBeLessThanOrEqual(6);
});

it('records which channel carried the code', function () {
    config([
        'services.otp.driver' => 'termii',
        'services.otp.termii.key' => 'test-key',
        'services.otp.termii.base_url' => TERMII_URL,
        'services.otp.termii.whatsapp.enabled' => true,
        'services.otp.termii.whatsapp.sender_id' => 'NeloWA',
        'services.otp.termii.sms_sender_id' => 'Nelo',
    ]);

    Http::fakeSequence(SEND_ENDPOINT)
        ->push(['code' => 'error', 'message' => 'no WhatsApp'], 200)
        ->push(accepted(), 200);

    $this->postJson('/api/v1/auth/otp/request', [
        'phone' => '08031234567',
        'purpose' => 'signup',
    ])->assertAccepted();

    // Support cannot answer "I never got the code" without this.
    expect(OtpChallenge::sole()->delivered_via)->toBe('sms');
});
