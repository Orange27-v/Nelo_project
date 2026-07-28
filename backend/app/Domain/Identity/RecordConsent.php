<?php

declare(strict_types=1);

namespace App\Domain\Identity;

use App\Models\Consent;
use App\Models\User;
use InvalidArgumentException;

/**
 * Record that someone accepted a named document at the current version.
 *
 * The version is taken from config rather than from the request: a client
 * that could name the version it was agreeing to could claim acceptance of a
 * text it never showed. Bumping `nelo.legal_version` therefore makes every
 * existing consent stale, which is the intent — a substantive change to the
 * handbook has to be agreed again.
 *
 * Nothing is ever updated in place. Re-accepting writes a new row, so the
 * history of what was agreed, and when, stays intact.
 */
final class RecordConsent
{
    public function __invoke(
        User $user,
        string $documentId,
        ?string $ipAddress = null,
        ?string $userAgent = null,
    ): Consent {
        $documents = config('nelo.legal_documents');

        if (! array_key_exists($documentId, $documents)) {
            throw new InvalidArgumentException("Unknown legal document: {$documentId}");
        }

        $version = (string) config('nelo.legal_version');

        return Consent::firstOrCreate(
            [
                'user_id' => $user->id,
                'document_id' => $documentId,
                'version' => $version,
            ],
            [
                'audience' => $documents[$documentId],
                'accepted_at' => now(),
                'ip_address' => $ipAddress,
                'user_agent' => $userAgent,
            ],
        );
    }
}
