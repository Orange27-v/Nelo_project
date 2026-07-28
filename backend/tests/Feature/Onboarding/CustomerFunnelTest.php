<?php

declare(strict_types=1);

use App\Models\Consent;
use App\Models\Interest;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->user = User::factory()->unonboarded()->create();

    Sanctum::actingAs($this->user, ['profile:customer']);

    $this->fashion = Interest::factory()->create(['slug' => 'fashion', 'name' => 'Fashion']);
    $this->food = Interest::factory()->create(['slug' => 'food', 'name' => 'Food']);
});

it('walks the funnel and reports what is still missing at each step', function () {
    // Straight out of OTP: nothing filled in.
    $this->getJson('/api/v1/session')->assertJsonPath('next_step', 'location');

    $this->putJson('/api/v1/customer/location', ['state' => 'Lagos', 'lga' => 'Ikeja'])
        ->assertOk()->assertJsonPath('next_step', 'interests');

    $this->putJson('/api/v1/customer/interests', ['interests' => ['fashion']])
        ->assertOk()->assertJsonPath('next_step', 'profile');

    $this->putJson('/api/v1/customer/profile', ['name' => 'Miracle Ojevwe'])
        ->assertOk()->assertJsonPath('next_step', 'terms');

    $this->postJson('/api/v1/customer/consent', ['document_id' => 'terms.user'])
        ->assertOk()->assertJsonPath('next_step', 'contact_permission');

    $this->putJson('/api/v1/customer/permissions', ['contact_permission' => true])
        ->assertOk()->assertJsonPath('next_step', 'done');
});

it('resumes where it stopped rather than starting again', function () {
    $this->putJson('/api/v1/customer/location', ['state' => 'Lagos', 'lga' => 'Ikeja']);

    // A new device, a new token, the same account.
    Sanctum::actingAs($this->user->fresh(), ['profile:customer']);

    $this->getJson('/api/v1/session')
        ->assertJsonPath('next_step', 'interests')
        ->assertJsonPath('user.state', 'Lagos');
});

describe('interests are a consent boundary', function () {
    it('requires at least one, or nobody can ever reach the account', function () {
        $this->putJson('/api/v1/customer/interests', ['interests' => []])
            ->assertStatus(422);
    });

    it('rejects a category that does not exist', function () {
        $this->putJson('/api/v1/customer/interests', ['interests' => ['not-a-category']])
            ->assertStatus(422);
    });

    it('removes a category when it is dropped from the set', function () {
        $this->putJson('/api/v1/customer/interests', ['interests' => ['fashion', 'food']]);

        expect($this->user->fresh()->interests)->toHaveCount(2);

        // Dropping one has to actually revoke that reach, not just add.
        $this->putJson('/api/v1/customer/interests', ['interests' => ['food']]);

        expect($this->user->fresh()->interests->pluck('slug')->all())->toBe(['food']);
    });
});

describe('consent', function () {
    it('records the document, version and time', function () {
        $this->postJson('/api/v1/customer/consent', ['document_id' => 'terms.user'])
            ->assertOk();

        $consent = Consent::sole();

        expect($consent->document_id)->toBe('terms.user')
            ->and($consent->version)->toBe(config('nelo.legal_version'))
            ->and($consent->accepted_at)->not->toBeNull()
            ->and($consent->ip_address)->not->toBeNull();
    });

    it('will not take the version from the client', function () {
        // A client that could name the version could claim acceptance of a
        // text it never displayed.
        $this->postJson('/api/v1/customer/consent', [
            'document_id' => 'terms.user',
            'version' => '0.1',
        ])->assertOk();

        expect(Consent::sole()->version)->toBe(config('nelo.legal_version'));
    });

    it('goes stale when the handbook version moves', function () {
        $this->putJson('/api/v1/customer/location', ['state' => 'Lagos', 'lga' => 'Ikeja']);
        $this->putJson('/api/v1/customer/interests', ['interests' => ['fashion']]);
        $this->putJson('/api/v1/customer/profile', ['name' => 'Miracle Ojevwe']);
        $this->postJson('/api/v1/customer/consent', ['document_id' => 'terms.user']);
        $this->putJson('/api/v1/customer/permissions', ['contact_permission' => true]);

        $this->getJson('/api/v1/session')->assertJsonPath('next_step', 'done');

        config(['nelo.legal_version' => '2.0']);

        // The old acceptance survives as evidence, but it no longer counts as
        // agreement to the current text.
        $this->getJson('/api/v1/session')->assertJsonPath('next_step', 'terms');
        expect(Consent::count())->toBe(1);
    });

    it('refuses a document that is not in the handbook', function () {
        $this->postJson('/api/v1/customer/consent', ['document_id' => 'terms.invented'])
            ->assertStatus(422);
    });

    it('does not duplicate a re-accepted version', function () {
        $this->postJson('/api/v1/customer/consent', ['document_id' => 'terms.user']);
        $this->postJson('/api/v1/customer/consent', ['document_id' => 'terms.user']);

        expect(Consent::count())->toBe(1);
    });
});

describe('profile', function () {
    it('refuses someone too young to enter a financial agreement', function () {
        $this->putJson('/api/v1/customer/profile', [
            'name' => 'Too Young',
            'dob' => now()->subYears(16)->toDateString(),
        ])->assertStatus(422)->assertJsonValidationErrors('dob');
    });

    it('accepts an adult', function () {
        $this->putJson('/api/v1/customer/profile', [
            'name' => 'Miracle Ojevwe',
            'dob' => now()->subYears(24)->toDateString(),
            'gender' => 'female',
        ])->assertOk();

        expect($this->user->fresh()->name)->toBe('Miracle Ojevwe');
    });
});

describe('profile separation', function () {
    it('refuses a business token on a customer route', function () {
        $user = User::factory()->create();
        $user->business()->create([
            'name' => 'Emeka Fashions',
            'category' => 'Fashion & Apparel',
        ]);

        Sanctum::actingAs($user, ['profile:business']);

        $this->putJson('/api/v1/customer/location', ['state' => 'Lagos', 'lga' => 'Ikeja'])
            ->assertForbidden();
    });

    it('refuses a suspended account', function () {
        Sanctum::actingAs(
            User::factory()->suspended()->create(),
            ['profile:customer'],
        );

        $this->putJson('/api/v1/customer/location', ['state' => 'Lagos', 'lga' => 'Ikeja'])
            ->assertForbidden();
    });

    it('refuses a token carrying no profile ability at all', function () {
        Sanctum::actingAs(User::factory()->create(), []);

        $this->putJson('/api/v1/customer/location', ['state' => 'Lagos', 'lga' => 'Ikeja'])
            ->assertForbidden();
    });
});
