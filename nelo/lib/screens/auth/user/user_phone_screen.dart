import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_event.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_state.dart';
import 'package:nelo/screens/auth/shared/funnel_scaffold.dart';
import 'package:nelo/models/nigerian_phone.dart';
import 'package:nelo/screens/headers/headers.dart';

/// CUSTOMER phone entry. Serves both branches:
/// - login  : "Welcome back" — no progress bar, it is a two-screen flow
/// - signup : step 1 of 8
///
/// The WhatsApp number is the account. There is no password to remember.
class UserPhoneScreen extends StatefulWidget {
  final bool isLogin;

  const UserPhoneScreen({super.key, required this.isLogin});

  @override
  State<UserPhoneScreen> createState() => _UserPhoneScreenState();
}

class _UserPhoneScreenState extends State<UserPhoneScreen> {
  final _controller = TextEditingController();
  /// Whatever the field currently holds. Not sent as-is — the field appends
  /// the dial code to the raw input, so `0803…` becomes `+2340803…`.
  String _typed = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isValid => NigerianPhone.isValid(_typed);

  void _submit() {
    // Normalised here rather than at the field, so what reaches the API is
    // always E.164 whatever shape somebody typed it in.
    final phone = NigerianPhone.tryParse(_typed);

    if (phone == null) return;

    context.read<UserAuthBloc>().add(UserPhoneSubmitted(phone.e164));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return FunnelScaffold(
      step: widget.isLogin ? 0 : 1,
      totalSteps: UserAuthState.totalSignupSteps,
      onBack: () => context.read<UserAuthBloc>().add(const UserAuthReset()),
      footer: CustomButton.primary(
        text: 'Send code',
        onPressed: _isValid ? _submit : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text(
            widget.isLogin ? 'Welcome back' : 'What\'s your WhatsApp number?',
            style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            widget.isLogin
                ? 'Enter the WhatsApp number you signed up with. '
                    'We\'ll send you a code to sign in.'
                : 'We\'ll send a one-time code to verify it. '
                    'This number becomes your Nelo account — no password needed.',
            style: textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 32),
          CustomTextField.phone(
            controller: _controller,
            labelText: 'WhatsApp Number',
            hintText: '801 234 5678',
            onChanged: (value) => setState(() => _typed = value),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lock_outline,
                size: 16,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Your number is never shared with a business until you '
                  'approve the sync.',
                  style: textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
