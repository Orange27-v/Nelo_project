import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_event.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_state.dart';
import 'package:nelo/screens/auth/shared/funnel_scaffold.dart';
import 'package:nelo/screens/auth/shared/otp_input.dart';
import 'package:nelo/screens/headers/headers.dart';

/// CUSTOMER OTP verification.
///
/// The code is checked by the server, never here — and the attempt cap and the
/// lockout live there too, so nothing on this screen can be worked around by
/// pressing harder.
///
/// Back returns to phone entry with the number intact rather than tearing down
/// the flow: the code already sent stays valid, and sending another costs money.
class UserOtpScreen extends StatefulWidget {
  final bool isLogin;
  final String phone;

  const UserOtpScreen({
    super.key,
    required this.isLogin,
    required this.phone,
  });

  @override
  State<UserOtpScreen> createState() => _UserOtpScreenState();
}

class _UserOtpScreenState extends State<UserOtpScreen> {
  /// Must match `nelo.otp.length` on the server, which is capped at 6 by
  /// Termii's WhatsApp template.
  static const _codeLength = 6;

  String _code = '';

  void _verify() {
    if (_code.length != _codeLength) return;

    context.read<UserAuthBloc>().add(UserOtpVerified(_code));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return BlocConsumer<UserAuthBloc, UserAuthState>(
      listenWhen: (before, after) =>
          before.errorMessage != after.errorMessage && after.hasError,
      listener: (context, state) {
        // The server's own wording. It is written for a customer and says what
        // to do next; replacing it with something generic loses that.
        AppToast.show(
          context,
          message: state.errorMessage ?? 'That did not work.',
          type: ToastType.error,
        );
      },
      builder: (context, state) {
        final locked = state.errorCode == 'challenge_locked';
        final expired = state.errorCode == 'code_expired';

        return FunnelScaffold(
          step: widget.isLogin ? 0 : 2,
          totalSteps: UserAuthState.totalSignupSteps,
          onBack: () =>
              context.read<UserAuthBloc>().add(const UserOtpDismissed()),
          footer: CustomButton.primary(
            text: state.isSubmitting ? 'Verifying…' : 'Verify',
            onPressed:
                _code.length != _codeLength || state.isSubmitting || locked
                    ? null
                    : _verify,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 16),
              Text(
                'Enter your code',
                style: textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                'We sent a $_codeLength-digit code to',
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                // Masked by the server: enough to recognise your own number,
                // not enough for someone reading over your shoulder.
                state.maskedPhone.isNotEmpty ? state.maskedPhone : widget.phone,
                style:
                    textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 32),

              OtpInput(
                length: _codeLength,
                onChanged: (code) => setState(() => _code = code),
                onCompleted: _verify,
              ),

              if (state.hasError) ...[
                const SizedBox(height: 16),
                _Problem(
                  message: state.errorMessage ?? '',
                  // Counted by the server, so somebody knows how close they
                  // are to being locked out rather than discovering it.
                  attemptsLeft: state.attemptsLeft,
                ),
              ],

              const SizedBox(height: 24),

              if (locked)
                Text(
                  'Too many attempts. Ask for a new code in a few minutes.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.error),
                )
              else
                OtpResendTimer(
                  // Seconds the SERVER says are left, so the countdown and the
                  // cooldown it describes cannot disagree.
                  seconds: state.resendCountdown().clamp(0, 600),
                  onResend: () => context
                      .read<UserAuthBloc>()
                      .add(const UserOtpResendRequested()),
                ),

              if (expired) ...[
                const SizedBox(height: 8),
                Text(
                  'That code has expired.',
                  style: textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// The server's refusal, shown in place rather than only as a toast — a toast
/// is gone in three seconds and this is the thing to act on.
class _Problem extends StatelessWidget {
  const _Problem({required this.message, this.attemptsLeft});

  final String message;
  final int? attemptsLeft;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 18, color: theme.colorScheme.error),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.error),
                ),
                if (attemptsLeft != null)
                  Text(
                    attemptsLeft == 1
                        ? 'One more attempt before this code is locked.'
                        : '$attemptsLeft attempts left.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error.withValues(alpha: 0.8),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
