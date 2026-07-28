<?php

declare(strict_types=1);

use App\Models\User;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    config([
        'services.paystack.secret' => 'sk_test_secret',
        'services.paystack.base_url' => 'https://api.paystack.co',
    ]);

    Cache::flush();

    $this->user = User::factory()->create();
});

it('returns banks with the codes a payout recipient needs', function () {
    Http::fake([
        'api.paystack.co/bank*' => Http::response([
            'status' => true,
            'data' => [
                ['name' => 'Zenith Bank', 'code' => '057', 'slug' => 'zenith-bank', 'active' => true],
                ['name' => 'Access Bank', 'code' => '044', 'slug' => 'access-bank', 'active' => true],
            ],
        ]),
    ]);

    Sanctum::actingAs($this->user);

    $response = $this->getJson('/api/v1/banks')->assertOk();

    // A name alone cannot create a transfer recipient, which is why the app
    // cannot ship its own list.
    expect($response->json('data.0'))->toBe([
        'name' => 'Access Bank',
        'code' => '044',
        'slug' => 'access-bank',
    ]);

    // Alphabetical, because the list is long and a customer is looking for
    // one specific bank.
    expect($response->json('data.1.name'))->toBe('Zenith Bank');
});

it('leaves out banks that cannot actually be paid', function () {
    Http::fake([
        'api.paystack.co/bank*' => Http::response([
            'status' => true,
            'data' => [
                ['name' => 'Live Bank', 'code' => '001', 'active' => true],
                ['name' => 'Dead Bank', 'code' => '002', 'active' => false],
                ['name' => 'Codeless Bank', 'code' => '', 'active' => true],
            ],
        ]),
    ]);

    Sanctum::actingAs($this->user);

    $names = $this->getJson('/api/v1/banks')->assertOk()->json('data.*.name');

    // Offering a destination that will fail at the transfer step is worse
    // than not offering it: the customer has already been told the money is
    // on its way.
    expect($names)->toBe(['Live Bank']);
});

it('does not call the provider once per withdrawal', function () {
    Http::fake([
        'api.paystack.co/bank*' => Http::response([
            'status' => true,
            'data' => [['name' => 'Zenith Bank', 'code' => '057', 'active' => true]],
        ]),
    ]);

    Sanctum::actingAs($this->user);

    $this->getJson('/api/v1/banks')->assertOk();
    $this->getJson('/api/v1/banks')->assertOk();

    Http::assertSentCount(1);
});

it('is not open to anonymous traffic', function () {
    Http::fake();

    $this->getJson('/api/v1/banks')->assertUnauthorized();

    // Nobody unauthenticated gets to drive calls billed to our Paystack key.
    Http::assertNothingSent();
});
