import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';
import 'package:nelo/logic/blocs/app/app_state.dart';
import 'package:nelo/screens/headers/headers.dart';

/// The fork between the two journeys.
///
/// After this screen the customer and business flows never touch — separate
/// blocs, separate screens, separate accent colours. This is the only place
/// a person chooses between them.
///
/// Layout follows reference/landing_auth.png: a large left-aligned headline,
/// a grey supporting line, then two borderless rows separated by a single
/// hairline divider.
class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: BackButton(
          onPressed: () =>
              context.read<AppBloc>().add(const OnboardingRestarted()),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              Text(
                'Choose your account type',
                style: textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Get started by selecting the account that fits your needs.',
                style: textTheme.bodyLarge?.copyWith(color: muted, height: 1.5),
              ),
              const SizedBox(height: 40),
              _RoleRow(
                icon: 'assets/images/icons/user.svg',
                accent: kPrimaryColor,
                title: 'Customer',
                // Per business, not per sync: a customer earns at most one
                // reward from any given business, and only if the connection
                // holds. "Every time you sync" promised both away.
                description:
                    'Earn ₦25 for each business you sync with and stay '
                    'connected to.',
                onTap: () => context
                    .read<AppBloc>()
                    .add(const RoleChosen(AppRole.customer)),
              ),
              Divider(
                height: 1,
                thickness: 1,
                color: theme.dividerColor.withValues(alpha: 0.4),
              ),
              _RoleRow(
                icon: 'assets/images/icons/business.svg',
                accent: kBusinessAccent,
                title: 'Business',
                description:
                    'Reach verified customers who chose your category, and pay '
                    'only for mutual syncs.',
                onTap: () => context
                    .read<AppBloc>()
                    .add(const RoleChosen(AppRole.business)),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

/// A single account-type option: tinted icon, title, description, chevron.
/// No surrounding border — the divider alone separates the two.
class _RoleRow extends StatelessWidget {
  final String icon;
  final Color accent;
  final String title;
  final String description;
  final VoidCallback onTap;

  const _RoleRow({
    required this.icon,
    required this.accent,
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.08),
              ),
              child: Center(
                child: SvgPicture.asset(
                  icon,
                  width: 24,
                  height: 24,
                  colorFilter: ColorFilter.mode(accent, BlendMode.srcIn),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Icon(
                Icons.chevron_right,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
