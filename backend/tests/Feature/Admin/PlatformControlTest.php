<?php

declare(strict_types=1);

use App\Models\Admin;
use App\Models\Business;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

// --- Metrics -------------------------------------------------------------

it('reports platform metrics', function () {
    Sanctum::actingAs(Admin::factory()->create(), ['*'], 'admin');

    User::factory()->count(3)->create();

    // A business is a profile on a user account, so this makes a fourth user.
    Business::factory()->create();

    $this->getJson('/api/v1/admin/metrics')
        ->assertOk()
        ->assertJsonPath('data.period_days', 30)
        ->assertJsonPath('data.growth.total_users', 4)
        ->assertJsonPath('data.growth.total_businesses', 1)
        ->assertJsonStructure(['data' => [
            'money' => ['platform_revenue_kobo', 'customer_balances_kobo', 'held_kobo', 'settlement_kobo'],
            'growth' => ['signups' => ['current', 'previous', 'delta']],
            'rewards' => ['sync', 'story_views'],
            'stories', 'queues' => ['pending_payouts', 'open_flags'],
        ]]);
});

it('accepts only the whitelisted windows', function () {
    Sanctum::actingAs(Admin::factory()->create(), ['*'], 'admin');

    $this->getJson('/api/v1/admin/metrics?period=7')->assertJsonPath('data.period_days', 7);
    $this->getJson('/api/v1/admin/metrics?period=90')->assertJsonPath('data.period_days', 90);

    // Anything else falls back rather than being honoured.
    $this->getJson('/api/v1/admin/metrics?period=3650')->assertJsonPath('data.period_days', 30);
});

/**
 * Growth from nothing is not a percentage. Rendering it as one makes an empty
 * week look like a triumph.
 */
it('reports no delta when the previous window was empty', function () {
    Sanctum::actingAs(Admin::factory()->create(), ['*'], 'admin');

    User::factory()->count(2)->create();

    $this->getJson('/api/v1/admin/metrics')
        ->assertOk()
        ->assertJsonPath('data.growth.signups.delta', null);
});

/**
 * A chart that omits the empty days draws a straight line across a quiet week
 * and makes it look like activity.
 */
it('returns a row for every day in the window, including empty ones', function () {
    Sanctum::actingAs(Admin::factory()->create(), ['*'], 'admin');

    User::factory()->create(['created_at' => now()->subDays(3)]);

    $series = $this->getJson('/api/v1/admin/metrics?period=7')
        ->assertOk()
        ->json('data.series');

    expect($series)->toHaveCount(8) // the window, plus today
        ->and($series[0])->toHaveKeys(['date', 'signups', 'connections', 'cleared_kobo']);

    $signups = array_sum(array_column($series, 'signups'));

    expect($signups)->toBe(1)
        ->and(array_filter($series, fn ($day) => $day['signups'] === 0))->not->toBeEmpty();
});

it('counts suspended accounts', function () {
    Sanctum::actingAs(Admin::factory()->create(), ['*'], 'admin');

    User::factory()->create(['suspended_at' => now(), 'suspension_reason' => 'x']);
    User::factory()->create();

    $this->getJson('/api/v1/admin/metrics')
        ->assertJsonPath('data.growth.suspended_users', 1);
});

// --- Staff ---------------------------------------------------------------

it('lets an owner list administrators', function () {
    Sanctum::actingAs(Admin::factory()->owner()->create(), ['*'], 'admin');
    Admin::factory()->count(2)->create();

    $this->getJson('/api/v1/admin/admins')->assertOk()->assertJsonCount(3, 'data');
});

it('keeps support out of administrator management', function () {
    Sanctum::actingAs(Admin::factory()->create(), ['*'], 'admin');

    $this->getJson('/api/v1/admin/admins')->assertForbidden();
    $this->postJson('/api/v1/admin/admins', [])->assertForbidden();
});

it('keeps finance out of administrator management', function () {
    Sanctum::actingAs(Admin::factory()->finance()->create(), ['*'], 'admin');

    $this->getJson('/api/v1/admin/admins')->assertForbidden();
});

it('creates an administrator', function () {
    Sanctum::actingAs(Admin::factory()->owner()->create(), ['*'], 'admin');

    $this->postJson('/api/v1/admin/admins', [
        'name' => 'New Person',
        'email' => 'new@nelo.test',
        'role' => Admin::FINANCE,
        'password' => 'a-long-enough-password',
    ])->assertCreated()->assertJsonPath('data.role', Admin::FINANCE);

    $created = Admin::where('email', 'new@nelo.test')->sole();

    // Cast to hashed on write — never stored as given.
    expect($created->password)->not->toBe('a-long-enough-password');
});

it('refuses a short password', function () {
    Sanctum::actingAs(Admin::factory()->owner()->create(), ['*'], 'admin');

    $this->postJson('/api/v1/admin/admins', [
        'name' => 'New Person',
        'email' => 'new@nelo.test',
        'role' => Admin::SUPPORT,
        'password' => 'short',
    ])->assertStatus(422);
});

it('lets a new administrator sign in', function () {
    Sanctum::actingAs(Admin::factory()->owner()->create(), ['*'], 'admin');

    $this->postJson('/api/v1/admin/admins', [
        'name' => 'New Person',
        'email' => 'new@nelo.test',
        'role' => Admin::SUPPORT,
        'password' => 'a-long-enough-password',
    ])->assertCreated();

    $this->app['auth']->forgetGuards();

    $this->postJson('/api/v1/admin/auth/login', [
        'email' => 'new@nelo.test',
        'password' => 'a-long-enough-password',
    ])->assertOk();
});

it('changes a role', function () {
    Sanctum::actingAs(Admin::factory()->owner()->create(), ['*'], 'admin');
    $staff = Admin::factory()->create();

    $this->patchJson("/api/v1/admin/admins/{$staff->id}", ['role' => Admin::FINANCE])
        ->assertOk()
        ->assertJsonPath('data.role', Admin::FINANCE);

    expect($staff->fresh()->canReleaseMoney())->toBeTrue();
});

it('disables an administrator and revokes their tokens', function () {
    Sanctum::actingAs(Admin::factory()->owner()->create(), ['*'], 'admin');

    $staff = Admin::factory()->create();
    $staff->createToken('dashboard');

    $this->postJson("/api/v1/admin/admins/{$staff->id}/disable")->assertOk();

    $staff->refresh();

    expect($staff->isDisabled())->toBeTrue()
        ->and($staff->tokens()->count())->toBe(0);
});

it('re-enables an administrator', function () {
    Sanctum::actingAs(Admin::factory()->owner()->create(), ['*'], 'admin');
    $staff = Admin::factory()->create(['disabled_at' => now()]);

    $this->deleteJson("/api/v1/admin/admins/{$staff->id}/disable")->assertOk();

    expect($staff->fresh()->isDisabled())->toBeFalse();
});

/**
 * The two ways an owner removes the last owner by accident.
 */
it('refuses to let an owner disable themselves', function () {
    $owner = Admin::factory()->owner()->create();
    Sanctum::actingAs($owner, ['*'], 'admin');

    $this->postJson("/api/v1/admin/admins/{$owner->id}/disable")->assertStatus(422);

    expect($owner->fresh()->isDisabled())->toBeFalse();
});

it('refuses to let an owner change their own role', function () {
    $owner = Admin::factory()->owner()->create();
    Sanctum::actingAs($owner, ['*'], 'admin');

    $this->patchJson("/api/v1/admin/admins/{$owner->id}", ['role' => Admin::SUPPORT])
        ->assertStatus(422);

    expect($owner->fresh()->isOwner())->toBeTrue();
});

// --- Activity ------------------------------------------------------------

it('reads back the audit trail', function () {
    $owner = Admin::factory()->owner()->create();
    Sanctum::actingAs($owner, ['*'], 'admin');

    $user = User::factory()->create();
    $this->postJson("/api/v1/admin/users/{$user->id}/suspend", ['reason' => 'Fraud'])->assertOk();

    $this->getJson('/api/v1/admin/activity')
        ->assertOk()
        ->assertJsonPath('data.0.description', 'user.suspended')
        ->assertJsonPath('data.0.causer.id', $owner->id)
        ->assertJsonPath('data.0.subject_type', 'User')
        ->assertJsonPath('data.0.properties.reason', 'Fraud');
});

it('filters the audit trail by action', function () {
    $owner = Admin::factory()->owner()->create();
    Sanctum::actingAs($owner, ['*'], 'admin');

    $user = User::factory()->create();
    $this->postJson("/api/v1/admin/users/{$user->id}/suspend", ['reason' => 'Fraud'])->assertOk();
    $this->deleteJson("/api/v1/admin/users/{$user->id}/suspend")->assertOk();

    $this->getJson('/api/v1/admin/activity?log_name=user.restored')
        ->assertOk()
        ->assertJsonCount(1, 'data');
});
