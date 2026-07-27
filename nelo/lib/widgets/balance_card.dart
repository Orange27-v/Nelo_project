import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_state.dart';
import 'package:nelo/screens/headers/headers.dart';

class BalanceCard extends StatefulWidget {
  /// What the headline figure means. The customer wallet pays out, so it
  /// defaults to the withdrawal wording; the business wallet only takes
  /// deposits and spends them, and overrides it.
  final String label;

  /// Pending earnings are a customer concept - a business has nothing
  /// clearing.
  final bool showPending;

  const BalanceCard({
    super.key,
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

    return BlocBuilder<WalletBloc, WalletState>(
      builder: (context, state) {
        final money =
            NumberFormat.currency(symbol: '₦', decimalDigits: 2);

        // The headline figure is what can actually be withdrawn. Pending
        // earnings sit underneath, labelled, so the number on the card and
        // the number on the withdraw screen never disagree.
        final formattedBalance = money.format(state.availableBalance);
        final formattedPending = money.format(state.pendingBalance);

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
                    if (widget.showPending && state.pendingBalance > 0) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(Icons.schedule,
                              size: 13,
                              color: Colors.white.withValues(alpha: 0.7)),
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
      },
    );
  }
}
