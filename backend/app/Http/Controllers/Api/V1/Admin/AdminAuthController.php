<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\AdminLoginRequest;
use App\Models\Admin;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

/**
 * The way in to the back office.
 *
 * This is the only password-authenticated surface in the system — the
 * marketplace has no passwords at all, only phone numbers and one-time codes.
 * It is also the surface behind which someone can approve payouts and read
 * every customer's phone number, so it is deliberately unhelpful to anyone
 * who does not already hold a credential.
 */
final class AdminAuthController extends Controller
{
    /**
     * How long a back-office session lasts.
     *
     * `config/sanctum.php` sets `'expiration' => null`, so a token minted
     * without an explicit expiry never expires — and the marketplace's
     * `issueToken()` does exactly that, because a phone that has to re-verify
     * by SMS every few hours is a bad app. The same choice here would mean a
     * permanent bearer credential for releasing money. Eight hours is a
     * working day; coming back tomorrow means logging in again.
     */
    private const SESSION_HOURS = 8;

    /**
     * A bcrypt hash of nothing in particular.
     *
     * Checked when the email matches no administrator, so that a miss costs
     * the same ~100ms of hashing as a hit. Without it the endpoint answers
     * unknown addresses measurably faster than known ones, which turns a login
     * form into a way to enumerate who works here.
     */
    private const TIMING_DECOY = '$2y$12$usesomesillystringfore7hnbRJHxXVLeakoG8K30oukPsA.ztMG';

    public function login(AdminLoginRequest $request): JsonResponse
    {
        $admin = Admin::where('email', $request->string('email')->toString())->first();

        $password = $request->string('password')->toString();

        if (! $admin || ! Hash::check($password, $admin->password)) {
            // Hash something regardless, then answer identically either way.
            // Distinguishing "no such account" from "wrong password" hands an
            // attacker half the credential for free.
            $admin || Hash::check($password, self::TIMING_DECOY);

            throw ValidationException::withMessages([
                'email' => 'Those details do not match an administrator.',
            ]);
        }

        // Same message the middleware uses, so a disabled administrator gets
        // one consistent story wherever they hit the API.
        if ($admin->isDisabled()) {
            throw ValidationException::withMessages([
                'email' => 'This administrator account is disabled.',
            ]);
        }

        $expiresAt = now()->addHours(self::SESSION_HOURS);

        // Abilities stay `['*']`. `EnsureAdmin` never inspects them, and the
        // real gate is `canReleaseMoney()` inside ApprovePayout — role-named
        // abilities here would look like a control without being one.
        $token = $admin->createToken('dashboard', ['*'], $expiresAt);

        $admin->forceFill(['last_login_at' => now()])->save();

        return response()->json([
            'token' => $token->plainTextToken,
            'expires_at' => $expiresAt->toIso8601String(),
            'admin' => $this->present($admin),
        ]);
    }

    /** Revokes only the token that made this call, never the admin's others. */
    public function logout(Admin $admin): JsonResponse
    {
        $admin->currentAccessToken()->delete();

        return response()->json(['ok' => true]);
    }

    public function me(Admin $admin): JsonResponse
    {
        return response()->json(['data' => $this->present($admin)]);
    }

    /**
     * Never the password hash, and never the whole model.
     *
     * @return array<string, mixed>
     */
    private function present(Admin $admin): array
    {
        return [
            'id' => $admin->id,
            'name' => $admin->name,
            'email' => $admin->email,
            'role' => $admin->role,

            // What the dashboard needs to decide which controls to render. It
            // is a convenience, not a control: the server refuses the action
            // regardless of what the interface chose to show.
            'can_release_money' => $admin->canReleaseMoney(),
            'is_owner' => $admin->isOwner(),

            'last_login_at' => $admin->last_login_at?->toIso8601String(),
        ];
    }
}
