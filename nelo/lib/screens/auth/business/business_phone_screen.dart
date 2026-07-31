import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_event.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_state.dart';
import 'package:nelo/screens/auth/shared/funnel_scaffold.dart';
import 'package:nelo/models/nigerian_phone.dart';
import 'package:nelo/screens/headers/headers.dart';

/// BUSINESS phone entry. Serves both branches:
/// - login    : "Welcome back" — no progress bar
/// - register : step 1 of 8
///
/// Asks for the business WhatsApp line specifically — the number customers
/// will save — not a personal number.
class BusinessPhoneScreen extends StatefulWidget {
  final bool isLogin;

  const BusinessPhoneScreen({super.key, required this.isLogin});

  @override
  State<BusinessPhoneScreen> createState() => _BusinessPhoneScreenState();
}

class _BusinessPhoneScreenState extends State<BusinessPhoneScreen> {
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

    context.read<BusinessAuthBloc>().add(BusinessPhoneSubmitted(phone.e164));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return FunnelScaffold(
      step: widget.isLogin ? 0 : 1,
      totalSteps: BusinessAuthState.totalRegistrationSteps,
      onBack: () =>
          context.read<BusinessAuthBloc>().add(const BusinessAuthReset()),
      footer: CustomButton(
        text: 'Send code',
        color: kBusinessAccent,
        textColor: kWhiteColor,
        onPressed: _isValid ? _submit : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text(
            widget.isLogin
                ? 'Welcome back'
                : 'Your business WhatsApp number',
            style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            widget.isLogin
                ? 'Enter the number your business account is registered with.'
                : 'This is the number customers will save when they sync with you, '
                    'so use the line you do business on.',
            style: textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 32),
          CustomTextField.phone(
            controller: _controller,
            labelText: 'Business WhatsApp Number',
            hintText: '801 234 5678',
            onChanged: (value) => setState(() => _typed = value),
          ),
        ],
      ),
    );
  }
}
