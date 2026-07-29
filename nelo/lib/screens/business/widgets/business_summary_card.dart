import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/navigation/navigation_bloc.dart';
import 'package:nelo/logic/blocs/navigation/navigation_event.dart';
import 'package:nelo/models/lead.dart';
import 'package:nelo/models/wallet.dart';
import 'package:nelo/screens/headers/headers.dart';

/// The merchant's headline figures.
///
/// Every number here is one the server computed. The card used to show a
/// hardcoded "1,240 syncs" and "1.2M reach" — the second of which is not a
/// metric this product has at all, and inventing an audience figure for a
/// business deciding how much to spend is the worst place to make something up.
///
/// "Syncs you can afford" replaces it, because that is the question a merchant
/// is actually asking when they look at a balance.
class BusinessSummaryCard extends StatelessWidget {
  const BusinessSummaryCard({
    super.key,
    required this.home,
    required this.wallet,
  });

  final BusinessHome home;
  final BusinessWallet wallet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Stack(
        children: [
          Positioned.fill(
            child: SvgPicture.asset(
              'assets/images/dashboard.svg',
              fit: BoxFit.cover,
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _Stat(
                        label: 'Synced customers',
                        value: '${home.syncedCustomers}',
                        icon: Icons.sync,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 40,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                    Expanded(
                      child: _Stat(
                        label: 'Accepted',
                        // Null until something has been answered: "0%" and "no
                        // data yet" are different claims, and a merchant reading
                        // 0% after two unanswered asks would conclude something
                        // the data does not support.
                        value: home.acceptanceRate == null
                            ? '—'
                            : '${home.acceptanceRate}%',
                        icon: Icons.show_chart,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Line(
                            label: 'Balance',
                            value: wallet.available.formatGrouped(),
                          ),
                          const SizedBox(height: 8),
                          // Held is shown next to available rather than folded
                          // into it: it is already committed to connections in
                          // their clearance window.
                          _Line(
                            label: 'Held for open syncs',
                            value: wallet.held.formatGrouped(),
                          ),
                          const SizedBox(height: 8),
                          _Line(
                            label: 'Syncs you can afford',
                            value: '${wallet.syncsAffordable}',
                            emphasised: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 110,
                      child: CustomButton.primary(
                        text: 'Top up',
                        onPressed: () => context
                            .read<NavigationBloc>()
                            .add(const BusinessTabChanged(3)),
                      ),
                    ),
                  ],
                ),
                if (wallet.syncsAffordable == 0) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 14,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Add funds to keep reaching customers — each sync '
                          'costs ${wallet.syncPrice.formatGrouped()}.',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.white.withValues(alpha: 0.7), size: 14),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: Colors.white.withValues(alpha: 0.7)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleLarge
              ?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    required this.value,
    this.emphasised = false,
  });

  final String label;
  final String value;
  final bool emphasised;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 12,
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: emphasised ? 16 : 12,
            ),
          ),
        ),
      ],
    );
  }
}
