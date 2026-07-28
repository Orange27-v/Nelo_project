import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_event.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_state.dart';
import 'package:nelo/screens/auth/shared/funnel_scaffold.dart';
import 'package:nelo/screens/auth/shared/otp_input.dart';
import 'package:nelo/screens/headers/headers.dart';

/// BUSINESS OTP verification.
///
/// Back returns to phone entry with the number intact.
class BusinessOtpScreen extends StatefulWidget {
  final bool isLogin;
  final String phone;

  const BusinessOtpScreen({
    super.key,
    required this.isLogin,
    required this.phone,
  });

  @override
  State<BusinessOtpScreen> createState() => _BusinessOtpScreenState();
}

class _BusinessOtpScreenState extends State<BusinessOtpScreen> {
  /// Must match `nelo.otp.length` on the server, capped at 6 by Termii's
  /// WhatsApp template.
  static const _codeLength = 6;

  String _code = '';

  /// Hand the code to the bloc.
  ///
  /// No modal and no local spinner: the bloc owns whether a verification is in
  /// flight, and a dialog opened here would have to be closed from a screen
  /// the bloc may already have swapped out.
  void _verify() {
    if (_code.length != _codeLength) return;

    context.read<BusinessAuthBloc>().add(BusinessOtpVerified(_code));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return BlocListener<BusinessAuthBloc, BusinessAuthState>(
      listenWhen: (before, after) =>
          before.errorMessage != after.errorMessage && after.hasError,
      // The server's own wording: it says what to do next, and replacing it
      // with something generic loses that.
      listener: (context, state) => AppToast.show(
        context,
        message: state.errorMessage ?? 'That did not work.',
        type: ToastType.error,
      ),
      child: FunnelScaffold(
        step: widget.isLogin ? 0 : 2,
        totalSteps: BusinessAuthState.totalRegistrationSteps,
        onBack: () =>
            context.read<BusinessAuthBloc>().add(const BusinessOtpDismissed()),
        footer: BlocBuilder<BusinessAuthBloc, BusinessAuthState>(
          builder: (context, state) => CustomButton(
            text: state.isSubmitting ? 'Verifying…' : 'Verify',
            color: kBusinessAccent,
            textColor: kWhiteColor,
            onPressed: _code.length != _codeLength ||
                    state.isSubmitting ||
                    state.errorCode == 'challenge_locked'
                ? null
                : _verify,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 16),
            Text(
              'Verify your business line',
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
            BlocBuilder<BusinessAuthBloc, BusinessAuthState>(
              builder: (context, state) => Text(
                // Masked by the server: enough to recognise your own number,
                // not enough for someone reading over your shoulder.
                state.maskedPhone.isNotEmpty
                    ? state.maskedPhone
                    : widget.phone,
                style:
                    textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 32),
            OtpInput(
              length: _codeLength,
              onChanged: (code) => setState(() => _code = code),
              onCompleted: _verify,
            ),
            const SizedBox(height: 24),
            BlocBuilder<BusinessAuthBloc, BusinessAuthState>(
              builder: (context, state) => OtpResendTimer(
                // Seconds the SERVER says are left, so the countdown and the
                // cooldown it describes cannot disagree.
                seconds: state.resendCountdown().clamp(0, 600),
                onResend: () => context
                    .read<BusinessAuthBloc>()
                    .add(const BusinessOtpResendRequested()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
