<?php

declare(strict_types=1);

use App\Support\Money;

it('holds naira as whole kobo', function () {
    expect(Money::fromNaira(25)->kobo)->toBe(2_500)
        ->and(Money::fromNaira('25')->kobo)->toBe(2_500)
        ->and(Money::fromNaira('25.5')->kobo)->toBe(2_550)
        ->and(Money::fromNaira('25.50')->kobo)->toBe(2_550)
        ->and(Money::fromNaira('0.01')->kobo)->toBe(1);
});

it('refuses a float, because that is the bug it exists to prevent', function () {
    // @phpstan-ignore-next-line — the point of the test is that this is refused
    Money::fromNaira(25.5);
})->throws(TypeError::class);

it('refuses something that is not an amount', function (string $input) {
    Money::fromNaira($input);
})->with(['25.555', '₦25', 'twenty five', '', '1,500'])
    ->throws(InvalidArgumentException::class);

it('handles negative amounts', function () {
    expect(Money::fromNaira('-25.50')->kobo)->toBe(-2_550)
        ->and(Money::fromNaira('-25.50')->toNaira())->toBe('-25.50')
        ->and(Money::fromNaira('-25')->absolute())->toEqualMoney(naira(25));
});

it('adds and subtracts without drift', function () {
    // The float version of this loop lands on 0.9999999999999999.
    $total = Money::zero();

    for ($i = 0; $i < 10; $i++) {
        $total = $total->plus(Money::fromNaira('0.10'));
    }

    expect($total)->toEqualMoney(naira(1));
});

it('formats for display', function () {
    expect(Money::fromNaira(25)->format())->toBe('₦25')
        ->and(Money::fromNaira('1500.50')->format())->toBe('₦1500.50')
        ->and(Money::zero()->format())->toBe('₦0');
});

it('crosses the wire as kobo', function () {
    expect(json_encode(['amount' => Money::fromNaira(25)]))->toBe('{"amount":2500}');
});

it('compares by value', function () {
    expect(naira(25)->equals(kobo(2_500)))->toBeTrue()
        ->and(naira(36)->greaterThan(naira(25)))->toBeTrue()
        ->and(naira(25)->lessThanOrEqual(naira(25)))->toBeTrue()
        ->and(Money::zero()->isZero())->toBeTrue();
});
