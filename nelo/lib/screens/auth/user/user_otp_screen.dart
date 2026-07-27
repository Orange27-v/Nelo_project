import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_event.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_state.dart';
import 'package:nelo/screens/auth/shared/funnel_scaffold.dart';
import 'package:nelo/screens/auth/shared/otp_input.dart';
import 'package:nelo/screens/headers/headers.dart';

/// CUSTOMER OTP verification.
///
/// Back returns to phone entry with the number intact — it does not
/// tear down the flow.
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
  String _code = '';
  bool _isVerifying = false;

  Future<void> _verify() async {
    if (_code.isEmpty || _isVerifying) return;
    setState(() => _isVerifying = true);

    final navigator = Navigator.of(context);
    final authBloc = context.read<UserAuthBloc>();

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const LoadingModal(
        title: 'Verifying',
        message: 'Checking your code...',
      ),
    );

    // Placeholder for the Kudisms verification call.
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;

    // Close the modal before advancing: the bloc swaps the screen out from
    // under this route, and a dialog left open would sit over the next one.
    navigator.pop();
    setState(() => _isVerifying = false);
    authBloc.add(const UserOtpVerified());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return FunnelScaffold(
      step: widget.isLogin ? 0 : 2,
      totalSteps: UserAuthState.totalSignupSteps,
      onBack: () => context.read<UserAuthBloc>().add(const UserOtpDismissed()),
      footer: CustomButton.primary(
        text: _isVerifying ? 'Verifying...' : 'Verify',
        onPressed: _code.isEmpty || _isVerifying ? null : _verify,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 16),
          Text(
            'Enter your code',
            style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            'We sent a 5-digit code on WhatsApp to',
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.phone,
            style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 32),
          OtpInput(
            onChanged: (code) => setState(() => _code = code),
            onCompleted: _verify,
          ),
          const SizedBox(height: 24),
          OtpResendTimer(
            onResend: () {
              CustomSnackBar.show(
                context,
                message: 'A new code is on its way.',
                contentType: ContentType.success,
              );
            },
          ),
        ],
      ),
    );
  }
}
