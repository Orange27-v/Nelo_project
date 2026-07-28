<?php

declare(strict_types=1);

namespace App\Domain\Compliance;

use App\Domain\Ledger\Wallet;
use App\Models\BankAccount;
use App\Models\Business;
use App\Models\Connection;
use App\Models\Consent;
use App\Models\ContactDisclosure;
use App\Models\Payout;
use App\Models\Reward;
use App\Models\User;

/**
 * Everything held about one person, in one bundle.
 *
 * The NDPA gives a data subject the right to see what is held. That includes
 * the parts they never entered themselves — who received their number, and
 * when — because those are the entries they are least able to reconstruct and
 * most likely to be asking about.
 */
final class ExportUserData
{
    public function __construct(private readonly Wallet $wallet) {}

    public function __invoke(User $user): array
    {
        $user->load(['interests', 'consents', 'bankAccounts', 'business']);

        return [
            'exported_at' => now()->toIso8601String(),
            'account' => [
                'id' => $user->id,
                'phone' => $user->phone,
                'name' => $user->name,
                'gender' => $user->gender,
                'date_of_birth' => $user->dob?->toDateString(),
                'bio' => $user->bio,
                'state' => $user->state,
                'lga' => $user->lga,
                'joined_at' => $user->created_at?->toIso8601String(),
                'settings' => [
                    'allow_syncing' => $user->allow_syncing,
                    'pause_earnings' => $user->pause_earnings,
                    'contact_permission' => $user->contact_permission,
                ],
            ],
            'interests' => $user->interests->pluck('name'),
            'consents' => $user->consents->map(fn (Consent $consent) => [
                'document' => $consent->document_id,
                'version' => $consent->version,
                'accepted_at' => $consent->accepted_at->toIso8601String(),
                'withdrawn_at' => $consent->withdrawn_at?->toIso8601String(),
            ]),
            'connections' => Connection::where('user_id', $user->id)
                ->with('business:id,name')
                ->get()
                ->map(fn (Connection $connection) => [
                    'business' => $connection->business->name,
                    'synced_at' => $connection->synced_at->toIso8601String(),
                    'status' => $connection->status,
                    'broken_at' => $connection->broken_at?->toIso8601String(),
                ]),
            'rewards' => Reward::where('user_id', $user->id)->with('business:id,name')->get()
                ->map(fn (Reward $reward) => [
                    'business' => $reward->business->name,
                    'amount_kobo' => $reward->amount_kobo,
                    'status' => $reward->status->value,
                    'synced_at' => $reward->synced_at->toIso8601String(),
                    'cleared_at' => $reward->cleared_at?->toIso8601String(),
                ]),
            /*
             * The part a person cannot reconstruct for themselves, and the
             * one they are most likely to be asking about: who was given
             * their number, and on what basis.
             */
            'contact_disclosures' => ContactDisclosure::where('subject_type', $user->getMorphClass())
                ->where('subject_id', $user->id)
                ->with('recipient')
                ->get()
                ->map(fn (ContactDisclosure $disclosure) => [
                    'disclosed_to' => $this->recipientName($disclosure),
                    'basis' => $disclosure->basis,
                    'disclosed_at' => $disclosure->disclosed_at->toIso8601String(),
                ]),
            'wallet' => [
                'available_kobo' => $this->wallet->forUser($user)->balance()->kobo,
            ],
            'payouts' => Payout::where('user_id', $user->id)->get()
                ->map(fn (Payout $payout) => [
                    'amount_kobo' => $payout->amount_kobo,
                    'status' => $payout->status,
                    'requested_at' => $payout->requested_at->toIso8601String(),
                ]),
            'bank_accounts' => $user->bankAccounts->map(fn (BankAccount $account) => [
                'bank' => $account->bank_name,
                'masked_number' => $account->maskedNumber(),
                'account_name' => $account->account_name,
            ]),
        ];
    }

    /**
     * Who received the number.
     *
     * The recipient is a morph to a User or a Business, and it can be gone —
     * an anonymised counterparty leaves the disclosure standing but nameless,
     * which is the honest answer rather than a crash mid-export.
     */
    private function recipientName(ContactDisclosure $disclosure): string
    {
        $recipient = $disclosure->recipient;

        return match (true) {
            $recipient instanceof Business => $recipient->name,
            $recipient instanceof User => $recipient->name ?? 'a closed account',
            default => 'a removed account',
        };
    }
}
