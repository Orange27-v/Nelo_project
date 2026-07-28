<?php

declare(strict_types=1);

namespace App\Services\Payments;

use App\Models\BankAccount;
use App\Support\Money;
use App\Support\PhoneNumber;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\PendingRequest;
use Illuminate\Http\Client\Response;
use Illuminate\Support\Facades\Http;

/**
 * Paystack, hand-written.
 *
 * `doc.md:2088` puts it exactly right: "Paystack is just a pipe — your backend
 * must enforce and validate the rules." Nothing in this class knows what a
 * withdrawal limit is or when a reward clears. It initialises charges, creates
 * recipients and sends transfers; every decision about whether it should
 * happen was made before anything got here.
 */
final class PaystackClient
{
    public function __construct(
        private readonly string $secretKey,
        private readonly string $baseUrl,
    ) {}

    /**
     * Start a checkout for a merchant top-up.
     *
     * `reference` is ours and is generated before Paystack sees it, so a
     * response that never arrives can still be reconciled against their
     * dashboard rather than becoming a mystery payment.
     */
    public function initializeTransaction(
        string $reference,
        Money $amount,
        string $email,
        array $metadata = [],
    ): array {
        return $this->send('post', '/transaction/initialize', [
            'reference' => $reference,
            'amount' => $amount->kobo,
            'email' => $email,
            'currency' => 'NGN',
            'metadata' => $metadata,
        ]);
    }

    /** Confirm what actually happened, rather than trusting the redirect. */
    public function verifyTransaction(string $reference): array
    {
        return $this->send('get', "/transaction/verify/{$reference}");
    }

    /**
     * Ask the bank who owns an account number.
     *
     * The name that comes back is the one stored. A name the customer typed
     * is how money reaches a stranger's account after a single transposed
     * digit.
     */
    public function resolveAccount(string $accountNumber, string $bankCode): array
    {
        return $this->send('get', '/bank/resolve', [
            'account_number' => $accountNumber,
            'bank_code' => $bankCode,
        ]);
    }

    /** Register a destination once; reuse it for every transfer after. */
    public function createTransferRecipient(BankAccount $account): array
    {
        return $this->send('post', '/transferrecipient', [
            'type' => 'nuban',
            'name' => $account->account_name,
            'account_number' => $account->account_number,
            'bank_code' => $account->bank_code,
            'currency' => 'NGN',
        ]);
    }

    /**
     * Send money out.
     *
     * The reference is ours and unique per payout, which is what makes a
     * retry after a timeout safe: Paystack rejects a duplicate rather than
     * sending a second transfer.
     */
    public function initiateTransfer(
        string $reference,
        Money $amount,
        string $recipientCode,
        string $reason,
    ): array {
        return $this->send('post', '/transfer', [
            'source' => 'balance',
            'reference' => $reference,
            'amount' => $amount->kobo,
            'recipient' => $recipientCode,
            'reason' => $reason,
        ]);
    }

    public function listBanks(): array
    {
        return $this->send('get', '/bank', ['country' => 'nigeria', 'perPage' => 100]);
    }

    /**
     * Verify a webhook signature.
     *
     * HMAC SHA-512 over the RAW body with the secret key. It must be the raw
     * body — re-encoding a decoded payload changes key order and whitespace,
     * and the signature stops matching for reasons that look like an attack.
     *
     * `hash_equals` rather than `===`, so the comparison does not leak the
     * signature one byte at a time through its own timing.
     */
    public function verifySignature(string $rawBody, ?string $signature): bool
    {
        if ($signature === null || $signature === '') {
            return false;
        }

        return hash_equals(hash_hmac('sha512', $rawBody, $this->secretKey), $signature);
    }

    /** A reference nobody else could guess or collide with. */
    public static function reference(string $prefix): string
    {
        return sprintf('%s_%s_%s', $prefix, now()->format('YmdHis'), bin2hex(random_bytes(6)));
    }

    /** Paystack expects the number without a leading '+'. */
    public static function recipientPhone(PhoneNumber $phone): string
    {
        return ltrim((string) $phone, '+');
    }

    private function send(string $method, string $path, array $payload = []): array
    {
        try {
            $response = $this->request()->{$method}($this->baseUrl.$path, $payload);
        } catch (ConnectionException $e) {
            throw PaystackException::unreachable($e->getMessage());
        }

        return $this->unwrap($response);
    }

    private function request(): PendingRequest
    {
        return Http::withToken($this->secretKey)
            ->acceptJson()
            ->timeout(30)
            // Money endpoints are idempotent on our own reference, so a retry
            // cannot double-send. Without that, retrying a transfer would be
            // reckless.
            ->retry(2, 1000, throw: false);
    }

    private function unwrap(Response $response): array
    {
        $body = $response->json() ?? [];

        if ($response->failed() || ($body['status'] ?? false) !== true) {
            throw PaystackException::rejected(
                $body['message'] ?? "HTTP {$response->status()}",
                $response->status(),
                $body,
            );
        }

        return $body['data'] ?? [];
    }
}
