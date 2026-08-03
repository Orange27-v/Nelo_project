<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Admin;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/**
 * Who works here.
 *
 * `admins.disabled_at` has been read by EnsureAdmin since the table was
 * created and written by nothing, which meant the only way to remove
 * somebody's access was to delete the row — losing the audit trail that says
 * what they did while they had it.
 *
 * Owner-only throughout. An administrator who can appoint administrators can
 * appoint themselves a higher role, so this is the one area where the role
 * check is the whole point rather than a detail.
 */
final class StaffController extends Controller
{
    public function index(Admin $admin): JsonResponse
    {
        $this->requireOwner($admin);

        return response()->json([
            'data' => Admin::query()
                ->orderBy('name')
                ->get(['id', 'name', 'email', 'role', 'last_login_at', 'disabled_at', 'created_at']),
        ]);
    }

    public function store(Request $request, Admin $admin): JsonResponse
    {
        $this->requireOwner($admin);

        $data = $request->validate([
            'name' => ['required', 'string', 'max:100'],
            'email' => ['required', 'string', 'email', 'max:255', Rule::unique('admins', 'email')],
            'role' => ['required', Rule::in([Admin::SUPPORT, Admin::FINANCE, Admin::OWNER])],

            /*
             * Long, because this account can move money and is reachable with
             * a password from anywhere the dashboard is. The marketplace has
             * no passwords at all; these are the only ones in the system.
             */
            'password' => ['required', 'string', 'min:12', 'max:255'],
        ]);

        // Cast to hashed on the model — pass the plain value, never a hash
        // made here.
        $created = Admin::create($data);

        activity()->causedBy($admin)->performedOn($created)
            ->withProperties(['role' => $created->role])->log('admin.created');

        return response()->json(['data' => $this->present($created)], 201);
    }

    public function updateRole(Request $request, Admin $admin, string $staffId): JsonResponse
    {
        $this->requireOwner($admin);
        $staff = $this->target($staffId);
        $this->refuseSelf($admin, $staff, 'change your own role');

        $request->validate([
            'role' => ['required', Rule::in([Admin::SUPPORT, Admin::FINANCE, Admin::OWNER])],
        ]);

        $staff->forceFill(['role' => $request->string('role')->toString()])->save();

        activity()->causedBy($admin)->performedOn($staff)
            ->withProperties(['role' => $staff->role])->log('admin.role_changed');

        return response()->json(['data' => $this->present($staff->fresh())]);
    }

    public function disable(Admin $admin, string $staffId): JsonResponse
    {
        $this->requireOwner($admin);
        $staff = $this->target($staffId);
        $this->refuseSelf($admin, $staff, 'disable yourself');

        $staff->forceFill(['disabled_at' => now()])->save();

        // Their tokens die with their access. EnsureAdmin would refuse them on
        // the next request anyway; this stops the dashboard holding a session
        // that looks live.
        $staff->tokens()->delete();

        activity()->causedBy($admin)->performedOn($staff)->log('admin.disabled');

        return response()->json(['data' => $this->present($staff->fresh())]);
    }

    public function enable(Admin $admin, string $staffId): JsonResponse
    {
        $this->requireOwner($admin);
        $staff = $this->target($staffId);

        $staff->forceFill(['disabled_at' => null])->save();

        activity()->causedBy($admin)->performedOn($staff)->log('admin.enabled');

        return response()->json(['data' => $this->present($staff->fresh())]);
    }

    /**
     * The administrator being acted on, looked up by hand.
     *
     * Deliberately not route-model-bound. These actions need two Admins — the
     * one doing it and the one it is done to — and Laravel refuses to inject
     * both: resolveMethodDependencies skips a type it thinks it has already
     * supplied, so a bound `Admin $staff` makes the container-bound
     * `Admin $admin` vanish and the call arrives one argument short. Taking
     * the id as a string sidesteps the collision, and findOrFail still gives a
     * 404 for one that does not exist.
     */
    private function target(string $id): Admin
    {
        return Admin::findOrFail($id);
    }

    private function requireOwner(Admin $admin): void
    {
        abort_unless($admin->isOwner(), 403, 'Only an owner may manage administrators.');
    }

    /**
     * An owner locking themselves out, or quietly promoting themselves, are
     * both one request away without this. The second is the reason the check
     * covers role changes and not just disabling.
     */
    private function refuseSelf(Admin $admin, Admin $staff, string $what): void
    {
        abort_if($admin->id === $staff->id, 422, "You cannot {$what}.");
    }

    /** @return array<string, mixed> */
    private function present(Admin $staff): array
    {
        return [
            'id' => $staff->id,
            'name' => $staff->name,
            'email' => $staff->email,
            'role' => $staff->role,
            'last_login_at' => $staff->last_login_at?->toIso8601String(),
            'disabled_at' => $staff->disabled_at?->toIso8601String(),
        ];
    }
}
