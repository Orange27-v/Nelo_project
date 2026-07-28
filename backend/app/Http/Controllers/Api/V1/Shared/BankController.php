<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Shared;

use App\Http\Controllers\Controller;
use App\Services\Payments\PaystackClient;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Cache;

/**
 * The bank list, with the codes payouts actually need.
 *
 * The app cannot ship this. A bank name is not enough to create a transfer
 * recipient — Paystack wants the code — and the list changes when banks merge
 * or a new microfinance bank is licensed, which in Nigeria is often. A
 * hardcoded list is a payout that fails at the last step for somebody who has
 * already been told their money is on the way.
 *
 * Cached for a day: it is the same answer for everybody, it is slow to fetch,
 * and it must not be a per-withdrawal round trip to a third party.
 */
final class BankController extends Controller
{
    private const CACHE_KEY = 'paystack.banks';

    public function __invoke(PaystackClient $paystack): JsonResponse
    {
        $banks = Cache::remember(
            self::CACHE_KEY,
            now()->addDay(),
            fn () => $this->fetch($paystack),
        );

        return response()->json(['data' => $banks]);
    }

    /**
     * @return list<array{name: string, code: string, slug: ?string}>
     */
    private function fetch(PaystackClient $paystack): array
    {
        // PaystackClient::send already unwraps the envelope and hands back
        // the `data` array, so this is the bank list itself.
        return collect($paystack->listBanks())
            // A bank we cannot pay to is worse than a bank that is missing:
            // it is a destination somebody can select and then be failed on.
            ->filter(fn (array $bank) => ($bank['active'] ?? false)
                && ($bank['code'] ?? '') !== '')
            ->map(fn (array $bank) => [
                'name' => (string) $bank['name'],
                'code' => (string) $bank['code'],
                'slug' => isset($bank['slug']) ? (string) $bank['slug'] : null,
            ])
            ->sortBy('name')
            ->values()
            ->all();
    }
}
