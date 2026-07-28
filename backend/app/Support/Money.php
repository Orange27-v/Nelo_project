<?php

declare(strict_types=1);

namespace App\Support;

use InvalidArgumentException;
use JsonSerializable;
use Stringable;

/**
 * An amount of naira, held as an integer number of kobo.
 *
 * The Flutter side models money as a `double` (see `PendingReward.amount`),
 * which is fine for drawing a balance card and wrong for a ledger: ₦0.1 has
 * no exact binary representation, so a few thousand additions drift. Nothing
 * server-side may hold money as a float — this class is the only way money
 * enters the application, and it never leaves integer arithmetic.
 */
final class Money implements JsonSerializable, Stringable
{
    private function __construct(public readonly int $kobo) {}

    public static function fromKobo(int $kobo): self
    {
        return new self($kobo);
    }

    /**
     * Build from naira.
     *
     * Accepts an int, or a string like "25" or "1500.50". A float is refused
     * on purpose: accepting one would reintroduce the rounding this class
     * exists to prevent, and every caller has an exact value available.
     */
    public static function fromNaira(int|string $naira): self
    {
        if (is_int($naira)) {
            return new self($naira * 100);
        }

        if (! preg_match('/^-?\d+(\.\d{1,2})?$/', $naira)) {
            throw new InvalidArgumentException(
                "Not an amount of naira: '{$naira}'. Expected digits with at most two decimal places."
            );
        }

        $negative = str_starts_with($naira, '-');
        [$whole, $fraction] = array_pad(explode('.', ltrim($naira, '-')), 2, '0');

        $kobo = ((int) $whole * 100) + (int) str_pad($fraction, 2, '0');

        return new self($negative ? -$kobo : $kobo);
    }

    public static function zero(): self
    {
        return new self(0);
    }

    public function plus(self $other): self
    {
        return new self($this->kobo + $other->kobo);
    }

    public function minus(self $other): self
    {
        return new self($this->kobo - $other->kobo);
    }

    /** Whole multiples only — there is no half-kobo to round into. */
    public function times(int $factor): self
    {
        return new self($this->kobo * $factor);
    }

    public function negated(): self
    {
        return new self(-$this->kobo);
    }

    public function absolute(): self
    {
        return new self(abs($this->kobo));
    }

    public function isZero(): bool
    {
        return $this->kobo === 0;
    }

    public function isPositive(): bool
    {
        return $this->kobo > 0;
    }

    public function isNegative(): bool
    {
        return $this->kobo < 0;
    }

    public function equals(self $other): bool
    {
        return $this->kobo === $other->kobo;
    }

    public function greaterThan(self $other): bool
    {
        return $this->kobo > $other->kobo;
    }

    public function greaterThanOrEqual(self $other): bool
    {
        return $this->kobo >= $other->kobo;
    }

    public function lessThan(self $other): bool
    {
        return $this->kobo < $other->kobo;
    }

    public function lessThanOrEqual(self $other): bool
    {
        return $this->kobo <= $other->kobo;
    }

    /** Decimal naira as a string — "2550" kobo becomes "25.50". */
    public function toNaira(): string
    {
        $sign = $this->kobo < 0 ? '-' : '';
        $absolute = abs($this->kobo);

        return sprintf('%s%d.%02d', $sign, intdiv($absolute, 100), $absolute % 100);
    }

    /** For display: "₦25" when whole, "₦25.50" when not. */
    public function format(): string
    {
        $naira = $this->toNaira();

        return '₦'.(str_ends_with($naira, '.00') ? substr($naira, 0, -3) : $naira);
    }

    /**
     * Kobo, so an amount crossing the wire cannot pick up a rounding error on
     * the way. Clients format from this; they never receive a decimal.
     */
    public function jsonSerialize(): int
    {
        return $this->kobo;
    }

    public function __toString(): string
    {
        return $this->format();
    }
}
