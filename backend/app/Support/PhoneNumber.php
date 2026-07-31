<?php

declare(strict_types=1);

namespace App\Support;

use InvalidArgumentException;

/**
 * Nigerian mobile numbers, normalised to E.164.
 *
 * The phone number is the account identifier, so "08031234567",
 * "+2348031234567" and "234 803 123 4567" must all resolve to one row. If
 * they do not, one person ends up with three accounts, three wallets and
 * three chances to earn the same reward from the same business.
 *
 * Validation is deliberately strict at the prefix level: `phone_number_screen`
 * disables Continue until the number looks real, because every OTP send is
 * billed by Termii.
 */
final class PhoneNumber
{
    private const COUNTRY_CODE = '234';

    /**
     * Mobile network codes issued in Nigeria, without the leading zero.
     *
     * Landline and non-mobile ranges are refused: an OTP sent to one is money
     * spent on a message nobody can read.
     */
    private const MOBILE_PREFIXES = [
        '701', '702', '703', '704', '705', '706', '707', '708', '709',
        '801', '802', '803', '804', '805', '806', '807', '808', '809',
        '810', '811', '812', '813', '814', '815', '816', '817', '818', '819',
        '901', '902', '903', '904', '905', '906', '907', '908', '909',
        '911', '912', '913', '915', '916', '917', '918',
    ];

    private function __construct(public readonly string $e164) {}

    public static function parse(string $input): self
    {
        $digits = preg_replace('/\D/', '', $input) ?? '';

        // 0803… → 803…; 234803… → 803…; +234803… → 803…
        //
        // Country code first, then the trunk zero, and both if present:
        // people write "+234 0803…" often enough that refusing it is a
        // support ticket rather than a safeguard. After a country code a
        // leading zero is never part of the number, so dropping it cannot be
        // ambiguous.
        $national = str_starts_with($digits, self::COUNTRY_CODE)
            ? substr($digits, 3)
            : $digits;

        if (str_starts_with($national, '0')) {
            $national = substr($national, 1);
        }

        if (strlen($national) !== 10) {
            throw new InvalidArgumentException(
                'A Nigerian mobile number has 10 digits after the country code.'
            );
        }

        if (! in_array(substr($national, 0, 3), self::MOBILE_PREFIXES, true)) {
            throw new InvalidArgumentException(
                'That is not a Nigerian mobile number.'
            );
        }

        return new self('+'.self::COUNTRY_CODE.$national);
    }

    public static function tryParse(string $input): ?self
    {
        try {
            return self::parse($input);
        } catch (InvalidArgumentException) {
            return null;
        }
    }

    public static function isValid(string $input): bool
    {
        return self::tryParse($input) !== null;
    }

    /**
     * For display next to an OTP field: "+234 80•• ••• 4567".
     *
     * Enough for someone to recognise their own number, not enough for a
     * shoulder-surfer to read it off the screen.
     */
    public function masked(): string
    {
        $national = substr($this->e164, 4);

        return sprintf(
            '+%s %s•• ••• %s',
            self::COUNTRY_CODE,
            substr($national, 0, 2),
            substr($national, -4),
        );
    }

    public function __toString(): string
    {
        return $this->e164;
    }
}
