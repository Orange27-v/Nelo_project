import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_event.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_state.dart';
import 'package:nelo/screens/auth/shared/funnel_scaffold.dart';
import 'package:nelo/screens/onboarding/shared/interest_selection_view.dart';
import 'package:nelo/screens/headers/headers.dart';

/// BUSINESS step 5 — who this business wants to reach.
///
/// Same category list as the customer picker, opposite meaning: the customer
/// declares who may reach them, the business declares who it wants to pay to
/// reach.
class BusinessAudienceScreen extends StatefulWidget {
  const BusinessAudienceScreen({super.key});

  @override
  State<BusinessAudienceScreen> createState() => _BusinessAudienceScreenState();
}

class _BusinessAudienceScreenState extends State<BusinessAudienceScreen> {
  List<String> _selected = const [];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final bloc = context.read<BusinessAuthBloc>();

    return FunnelScaffold(
      step: 6,
      totalSteps: BusinessAuthState.totalRegistrationSteps,
      onBack: () => bloc.add(const BusinessStepBack()),
      footer: CustomButton(
        text: _selected.isEmpty
            ? 'Pick at least one'
            : 'Continue with ${_selected.length} selected',
        color: kBusinessAccent,
        textColor: kWhiteColor,
        onPressed: _selected.isEmpty
            ? null
            : () => bloc.add(BusinessAudienceSubmitted(_selected)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text(
            'Who do you want to reach?',
            style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            'We will only show you customers who chose these categories, so '
            'you never pay to reach someone uninterested.',
            style: textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 24),
          InterestSelectionView(
            accent: kBusinessAccent,
            onSelectionChanged: (selection) =>
                setState(() => _selected = selection),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
