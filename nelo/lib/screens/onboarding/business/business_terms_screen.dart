import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_event.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_state.dart';
import 'package:nelo/models/legal_document.dart';
import 'package:nelo/screens/auth/shared/funnel_scaffold.dart';
import 'package:nelo/data/repositories/session_repository.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/widgets/stale_terms_notice.dart';

/// BUSINESS step 6 — merchant terms.
///
/// States the merchant side of the bargain: you pay per sync, the customer
/// earns, the platform takes a fee. Deliberately different content from the
/// customer terms screen, which states the earning side.
class BusinessTermsScreen extends StatefulWidget {
  const BusinessTermsScreen({super.key});

  @override
  State<BusinessTermsScreen> createState() => _BusinessTermsScreenState();
}

class _BusinessTermsScreenState extends State<BusinessTermsScreen> {
  bool _agreed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    // Accepting terms this build cannot display would record a signature
    // against text nobody was shown.
    if (context.read<SessionRepository>().current?.needsAppUpdateForTerms ??
        false) {
      return const StaleTermsNotice(accent: kBusinessAccent);
    }

    return FunnelScaffold(
      step: 7,
      totalSteps: BusinessAuthState.totalRegistrationSteps,
      onBack: () =>
          context.read<BusinessAuthBloc>().add(const BusinessStepBack()),
      footer: CustomButton(
        text: 'Agree and continue',
        color: kBusinessAccent,
        textColor: kWhiteColor,
        onPressed: _agreed
            ? () => context
                .read<BusinessAuthBloc>()
                .add(const BusinessTermsAccepted())
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text(
            'How you pay for syncs',
            style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),

          // Pricing breakdown — the core commercial term.
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: kBusinessAccent.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(kDefaultBorderRadius),
              border: Border.all(color: kBusinessAccent.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                Text(
                  '₦36',
                  style: textTheme.headlineMedium?.copyWith(
                    color: kBusinessAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'per completed sync',
                  style: textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),
                _row(context, 'Goes to the customer', '₦25'),
                const SizedBox(height: 8),
                _row(context, 'Platform fee', '₦11'),
              ],
            ),
          ),
          const SizedBox(height: 24),

          _point(
            context,
            Icons.handshake_outlined,
            'You only pay for mutual syncs',
            'A sync completes when the customer saves your contact back. '
                'No mutual save, no charge.',
          ),
          _point(
            context,
            Icons.tune,
            'You choose who you reach',
            'Filter by location and interest so every naira goes to someone '
                'who opted into your category.',
          ),
          _point(
            context,
            Icons.account_balance_wallet_outlined,
            'Pay as you go',
            'No subscription. Top up your wallet and spend only what you use.',
          ),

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
                    activeColor: kBusinessAccent,
                    onChanged: (value) =>
                        setState(() => _agreed = value ?? false),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        'I agree to the merchant terms and the ₦36 per-sync '
                        'charge.',
                        style: textTheme.bodyMedium,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const LegalLinks(audience: LegalAudience.business),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: textTheme.bodyMedium),
        Text(
          value,
          style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _point(
      BuildContext context, IconData icon, String title, String body) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: kBusinessAccent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: kBusinessAccent, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style:
                      textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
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
