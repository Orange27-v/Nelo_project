import 'package:nelo/models/money.dart';
import 'package:nelo/screens/headers/headers.dart';

class BalanceCard extends StatefulWidget {
  /// What the headline figure means. The customer wallet pays out, so it
  /// defaults to the withdrawal wording; the business wallet only takes
  /// deposits and spends them, and overrides it.
  final String label;

  /// Pending earnings are a customer concept - a business has nothing
  /// clearing.
  final bool showPending;

  /// What can be withdrawn now.
  final Money available;

  /// Earned but still inside its clearance window — not money yet, because a
  /// connection broken first forfeits it.
  final Money pending;

  const BalanceCard({
    super.key,
    required this.available,
    this.pending = Money.zero,
    this.label = 'Available to withdraw',
    this.showPending = true,
  });

  @override
  BalanceCardState createState() => BalanceCardState();
}

class BalanceCardState extends State<BalanceCard> {
  bool _isVisible = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // The headline figure is what can actually be withdrawn. Pending earnings
    // sit underneath, labelled, so the number on the card and the number on
    // the withdraw screen never disagree — both are the server's, in kobo.
    final formattedBalance = widget.available.formatGrouped();
    final formattedPending = widget.pending.formatGrouped();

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
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      _isVisible ? formattedBalance : '****',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        _isVisible
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: Colors.white,
                        size: 24,
                      ),
                      onPressed: () {
                        setState(() {
                          _isVisible = !_isVisible;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  widget.label,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
                if (widget.showPending && widget.pending.isPositive) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.schedule,
                          size: 13, color: Colors.white.withValues(alpha: 0.7)),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          _isVisible
                              ? '$formattedPending pending — clears after '
                                  '$kEarningsClearanceDays days if the '
                                  'connection holds'
                              : '**** pending',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.7),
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
