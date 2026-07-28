<?php

declare(strict_types=1);

use App\Support\Money;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

pest()->extend(TestCase::class)
    ->use(RefreshDatabase::class)
    ->in('Feature');

/*
|--------------------------------------------------------------------------
| Expectations
|--------------------------------------------------------------------------
*/

/**
 * Compare money by value. Without this a failure reads as two object dumps
 * rather than "expected ₦25, got ₦36".
 */
expect()->extend('toEqualMoney', function (Money $expected) {
    /** @var Money $actual */
    $actual = $this->value;

    expect($actual->kobo)->toBe(
        $expected->kobo,
        "expected {$expected->format()}, got {$actual->format()}"
    );

    return $this;
});

/*
|--------------------------------------------------------------------------
| Helpers
|--------------------------------------------------------------------------
*/

function naira(int|string $amount): Money
{
    return Money::fromNaira($amount);
}

function kobo(int $amount): Money
{
    return Money::fromKobo($amount);
}
