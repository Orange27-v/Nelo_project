import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_event.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_state.dart';
import 'package:nelo/models/legal_document.dart';
import 'package:nelo/screens/auth/shared/funnel_scaffold.dart';
import 'package:nelo/data/repositories/session_repository.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/widgets/stale_terms_notice.dart';

/// CUSTOMER step 6 — earning terms and consent.
///
/// The customer side of the bargain: you choose, you save back, and you are
/// paid for a connection that holds. The business terms screen states the
/// opposite side (you pay per sync).
class UserTermsScreen extends StatefulWidget {
  const UserTermsScreen({super.key});

  @override
  State<UserTermsScreen> createState() => _UserTermsScreenState();
}

class _UserTermsScreenState extends State<UserTermsScreen> {
  bool _agreed = false;

  static const _points = [
    (
      Icons.checklist_rtl,
      'You choose who reaches you',
      'Only businesses in the categories you picked can request a sync.',
    ),
    (
      Icons.contacts_outlined,
      'You must save them back',
      'A sync only counts when both sides save each other. That is the deal.',
    ),
    (
      Icons.savings_outlined,
      'You earn ₦25 per business',
      'One reward for each business you connect with — not one per sync.',
    ),
    // The window is a condition, not a payment delay, and this screen is
    // where consent is given: the forfeit has to be stated here rather than
    // discovered later at the unsync confirmation.
    (
      Icons.hourglass_bottom,
      'It clears after $kEarningsClearanceDays days',
      'Nothing is credited at the sync itself. The ₦25 is set aside, and '
          'becomes yours only if the connection is still standing — unsync '
          'before then and you lose it.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    // Accepting terms this build cannot display would record a signature
    // against text nobody was shown.
    if (context.read<SessionRepository>().current?.needsAppUpdateForTerms ??
        false) {
      return const StaleTermsNotice(accent: kPrimaryColor);
    }

    return FunnelScaffold(
      step: 7,
      totalSteps: UserAuthState.totalSignupSteps,
      onBack: () => context.read<UserAuthBloc>().add(const UserStepBack()),
      footer: CustomButton.primary(
        text: 'Start earning',
        onPressed: _agreed
            ? () => context.read<UserAuthBloc>().add(const UserTermsAccepted())
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text(
            'You earn ₦25 when a connection holds',
            style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          ..._points.map((point) {
            final (icon, title, body) = point;
            return Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: kPrimaryColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: kPrimaryColor, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          body,
                          style: textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => setState(() => _agreed = !_agreed),
            borderRadius: BorderRadius.circular(kDefaultBorderRadius),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _agreed,
                    activeColor: kPrimaryColor,
                    onChanged: (value) =>
                        setState(() => _agreed = value ?? false),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        'I agree to be synced only with businesses I approve.',
                        style: textTheme.bodyMedium,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // The summary above is the honest short version; these are the
          // documents it summarises. Agreeing without a route to the full
          // text is not informed consent.
          const LegalLinks(audience: LegalAudience.user),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
