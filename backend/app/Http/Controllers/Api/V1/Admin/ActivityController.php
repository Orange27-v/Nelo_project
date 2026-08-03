<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Spatie\Activitylog\Models\Activity;

/**
 * What administrators have done.
 *
 * Every admin action already writes here — activitylog has been installed and
 * called since the back office was built. It just had no reader, which meant
 * the audit trail existed but could only be consulted with a database client.
 *
 * Read-only by construction: there is no endpoint that edits or deletes an
 * entry, because an audit log an administrator can edit is not one.
 */
final class ActivityController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
        $query = Activity::query()
            ->with(['causer', 'subject'])
            ->latest('id');

        if ($request->filled('log_name')) {
            $query->where('description', $request->string('log_name')->toString());
        }

        if ($request->filled('causer_id')) {
            $query->where('causer_id', $request->integer('causer_id'));
        }

        if ($request->filled('subject_type')) {
            $query->where('subject_type', $request->string('subject_type')->toString());
        }

        if ($request->filled('subject_id')) {
            $query->where('subject_id', $request->integer('subject_id'));
        }

        $page = $query->paginate(50)->withQueryString();

        $page->getCollection()->transform(fn (Activity $entry) => [
            'id' => $entry->id,
            'description' => $entry->description,

            // Who did it. Null for anything the system did to itself — a
            // reward clearing on a schedule has no causer, and pretending it
            // had one would be worse than saying so.
            'causer' => $entry->causer ? [
                'id' => $entry->causer->getKey(),
                'name' => $this->nameOf($entry->causer),
            ] : null,

            'subject_type' => $entry->subject_type ? class_basename($entry->subject_type) : null,
            'subject_id' => $entry->subject_id,
            'subject_name' => $this->nameOf($entry->subject),

            'properties' => $entry->properties,
            'created_at' => $entry->created_at?->toIso8601String(),
        ]);

        return response()->json($page);
    }

    /**
     * A human label for whatever this entry points at, when there is one.
     *
     * The subject is a morph and can be anything that has ever been logged
     * against — a User, a Business, a Story, or a row of platform rates. Only
     * some of those have a name, and asking one that does not throws a
     * MissingAttributeException rather than answering null. That would turn
     * the entire audit trail into a 500 the first time an administrator
     * changed a setting, which is precisely when you want to read it.
     */
    private function nameOf(?Model $model): ?string
    {
        if (! $model || ! array_key_exists('name', $model->getAttributes())) {
            return null;
        }

        $name = $model->getAttribute('name');

        return is_string($name) ? $name : null;
    }
}
