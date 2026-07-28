<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Shared;

use App\Domain\Compliance\AnonymiseAccount;
use App\Domain\Compliance\ErasureRefused;
use App\Domain\Compliance\ExportUserData;
use App\Http\Controllers\Controller;
use App\Models\DataRequest;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * The data subject exercising their own rights.
 *
 * Deliberately self-service rather than a support ticket: a right you have to
 * ask a human for is a right with a queue in front of it.
 */
final class MeController extends Controller
{
    /** Everything held about the caller. */
    public function export(Request $request, ExportUserData $export): JsonResponse
    {
        DataRequest::create([
            'user_id' => $request->user()->id,
            'kind' => DataRequest::EXPORT,
            'status' => DataRequest::COMPLETED,
            'requested_at' => now(),
            'completed_at' => now(),
        ]);

        return response()->json($export($request->user()));
    }

    /**
     * Close the account.
     *
     * Anonymises. The consequences the app already lists in
     * `delete_account_sheet.dart` are what actually happens here — and the
     * refusals are real: money still in the account, or a withdrawal in
     * flight, both block it with a reason that resolves.
     */
    public function destroy(Request $request, AnonymiseAccount $anonymise): JsonResponse
    {
        $user = $request->user();

        $requested = DataRequest::create([
            'user_id' => $user->id,
            'kind' => DataRequest::ERASURE,
            'status' => DataRequest::PENDING,
            'requested_at' => now(),
        ]);

        try {
            $anonymise($user);
        } catch (ErasureRefused $e) {
            // Recorded as refused, with the reason. Leaving it pending would
            // park a request in the NDPA queue that nobody ever answered —
            // and refusing is itself a regulated act that has to be evidenced.
            $requested->forceFill([
                'status' => DataRequest::REFUSED,
                'refusal_reason' => $e->errorCode,
                'completed_at' => now(),
            ])->save();

            throw $e;
        }

        $requested->forceFill([
            'status' => DataRequest::COMPLETED,
            'completed_at' => now(),
        ])->save();

        return response()->json(status: 204);
    }
}
