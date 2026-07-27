import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_event.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_state.dart';
import 'package:nelo/screens/auth/shared/funnel_scaffold.dart';
import 'package:nelo/screens/onboarding/shared/interest_selection_view.dart';
import 'package:nelo/screens/headers/headers.dart';

/// CUSTOMER step 4 — what the customer wants to hear about.
///
/// This is the consent boundary: only businesses in these categories may
/// reach this customer.
class UserInterestsScreen extends StatefulWidget {
  const UserInterestsScreen({super.key});

  @override
  State<UserInterestsScreen> createState() => _UserInterestsScreenState();
}

class _UserInterestsScreenState extends State<UserInterestsScreen> {
  List<String> _selected = const [];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final bloc = context.read<UserAuthBloc>();

    return FunnelScaffold(
      step: 5,
      totalSteps: UserAuthState.totalSignupSteps,
      onBack: () => bloc.add(const UserStepBack()),
      footer: CustomButton.primary(
        text: _selected.isEmpty
            ? 'Pick at least one'
            : 'Continue with ${_selected.length} selected',
        onPressed: _selected.isEmpty
            ? null
            : () => bloc.add(UserInterestsSubmitted(_selected)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text(
            'What are you interested in?',
            style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            'Only businesses in the categories you pick can ask to sync '
            'with you. You can change this any time.',
            style: textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 24),
          InterestSelectionView(
            accent: kPrimaryColor,
            onSelectionChanged: (selection) =>
                setState(() => _selected = selection),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
