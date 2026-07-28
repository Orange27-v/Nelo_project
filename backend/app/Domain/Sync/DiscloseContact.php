<?php

declare(strict_types=1);

namespace App\Domain\Sync;

use App\Models\Connection;
use App\Models\ContactDisclosure;
use Illuminate\Database\Eloquent\Model;

/**
 * Records that a phone number crossed from one party to the other.
 *
 * The single most important rule in the system, and it has exactly one gate:
 *
 * > A business never receives a customer's phone number before that customer
 * > has accepted.
 *
 * Lead search returns a name, a city and some interests. It does not return a
 * number, and no query anywhere should be able to produce one — a business
 * paying to reach people is not the same as a business being handed a contact
 * list. The number is released here, at acceptance, and every release writes
 * a row.
 *
 * Under the NDPA (`term_policies_conditions.md:3082`) that row is the evidence
 * the disclosure was consented. Without it you cannot answer a regulator, and
 * you cannot answer a customer asking who has their number.
 */
final class DiscloseContact
{
    /**
     * Both directions at once, because a mutual sync is mutual: each side
     * saves the other, so each side receives the other's number.
     *
     * @return array{0: ContactDisclosure, 1: ContactDisclosure}
     */
    public function forConnection(Connection $connection): array
    {
        return [
            $this->record(
                subject: $connection->user,
                recipient: $connection->business,
                connection: $connection,
            ),
            $this->record(
                subject: $connection->business,
                recipient: $connection->user,
                connection: $connection,
            ),
        ];
    }

    private function record(
        Model $subject,
        Model $recipient,
        Connection $connection,
    ): ContactDisclosure {
        // firstOrCreate, because re-reading a connection's contact details is
        // ordinary — the app re-saves them if the device lost them — and a
        // second read is not a second disclosure.
        return ContactDisclosure::firstOrCreate(
            [
                'subject_type' => $subject->getMorphClass(),
                'subject_id' => $subject->getKey(),
                'recipient_type' => $recipient->getMorphClass(),
                'recipient_id' => $recipient->getKey(),
                'connection_id' => $connection->id,
            ],
            [
                'basis' => ContactDisclosure::BASIS_MUTUAL_SYNC,
                'disclosed_at' => now(),
                'created_at' => now(),
            ],
        );
    }
}
