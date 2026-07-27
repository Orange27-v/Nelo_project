import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/business/business_bloc.dart';
import 'package:nelo/logic/blocs/business/business_event.dart';
import 'package:nelo/logic/blocs/business/business_state.dart';
import 'package:nelo/models/insights.dart';
import 'package:nelo/screens/business/widgets/business_app_bar_actions.dart';
import 'package:nelo/screens/headers/headers.dart';

/// BUSINESS profile — what a customer sees before deciding to sync.
///
/// Mirrors the customer profile screen's structure (header card, a stats
/// strip, then grouped detail rows) in the teal business accent.
class BusinessProfileScreen extends StatefulWidget {
  const BusinessProfileScreen({super.key});

  @override
  State<BusinessProfileScreen> createState() => _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends State<BusinessProfileScreen> {
  static const _accent = kBusinessAccent;

  @override
  void initState() {
    super.initState();
    // The strip shows insight figures, so make sure they are loaded.
    context.read<BusinessBloc>().add(const LoadBusinessInsights());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<BusinessBloc, BusinessState>(
      builder: (context, state) {
        final name =
            state.businessName.isEmpty ? 'Your business' : state.businessName;

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: CustomAppBar(
            title: 'Business Profile',
            showBackButton: Navigator.of(context).canPop(),
            onBackButtonPressed: () => Navigator.of(context).pop(),
            actions: const [BusinessAppBarActions()],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              ProfileHeaderCard(
                name: name,
                subtitle: state.category.isEmpty
                    ? 'Add a category so customers can find you'
                    : state.category,
                accent: _accent,
                isVerified: state.isVerified,
                actionLabel: 'Edit profile',
                onAction: () {},
              ),
              const SizedBox(height: 16),
              _StatsStrip(
                accent: _accent,
                items: [
                  ('${state.syncedCustomers}', 'Synced'),
                  ('${(state.acceptanceRate * 100).round()}%', 'Accepted'),
                  (compactCount(state.reach), 'Reach'),
                ],
              ),
              const SizedBox(height: 24),
              SettingsGroup(
                label: 'Business details',
                children: [
                  SettingsRow(
                    icon: CupertinoIcons.location,
                    title: 'Location',
                    value: state.location,
                    accent: _accent,
                    onTap: () {},
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.clock,
                    title: 'Working hours',
                    value: state.workingHours,
                    accent: _accent,
                    onTap: () {},
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.doc_text,
                    title: 'Description',
                    accent: _accent,
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SettingsGroup(
                label: 'Growth',
                children: [
                  SettingsRow(
                    icon: CupertinoIcons.chart_bar,
                    title: 'Insights',
                    accent: _accent,
                    onTap: () {},
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.rocket,
                    title: 'Promote business',
                    accent: _accent,
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Three compact figures under the header.
class _StatsStrip extends StatelessWidget {
  final List<(String, String)> items;
  final Color accent;

  const _StatsStrip({required this.items, required this.accent});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            Expanded(
              child: Column(
                children: [
                  Text(
                    items[i].$1,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    items[i].$2,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.45),
                    ),
                  ),
                ],
              ),
            ),
            if (i != items.length - 1)
              Container(
                width: 1,
                height: 28,
                color: theme.dividerColor.withValues(alpha: 0.5),
              ),
          ],
        ],
      ),
    );
  }
}
