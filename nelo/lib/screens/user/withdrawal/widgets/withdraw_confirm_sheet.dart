import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/models/wallet.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/withdrawal/withdraw_result_screen.dart';

/// Last look before the money moves.
///
/// A sheet rather than a full review screen — there are only three facts to
/// check, and keeping the amount screen behind it means correcting a typo is
/// one tap, not a back-navigation.
///
/// Nothing here promises a delivery time. Above the auto-approve threshold a
/// payout waits for a human, and a screen that had already said "within ten
/// minutes" would have lied before anyone looked at it.
class WithdrawConfirmSheet extends StatelessWidget {
  const WithdrawConfirmSheet({
    super.key,
    required this.amount,
    required this.account,
  });

  final Money amount;
  final PayoutAccount account;

  static void show({
    required BuildContext context,
    required Money amount,
    required PayoutAccount account,
  }) {
    AppBottomSheet.show(
      context: context,
      child: WithdrawConfirmSheet(amount: amount, account: account),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return BlocConsumer<WalletBloc, WalletState>(
      listenWhen: (previous, current) =>
          previous.outcome != current.outcome &&
          current.outcome != WithdrawalOutcome.none,
      listener: (context, state) {
        final navigator = Navigator.of(context);

        if (state.outcome == WithdrawalOutcome.rejected) {
          // The money has not moved. Close the sheet and leave them on the
          // amount screen with the server's reason, so the number they typed
          // is still there to correct.
          navigator.pop();

          AppToast.show(
            context,
            message: state.message ?? 'That withdrawal was not accepted.',
            type: ToastType.error,
          );

          return;
        }

        final payout = state.payout;
        if (payout == null) return;

        // Close the sheet, then replace the amount screen with the result so
        // Back from the receipt lands on the wallet, not a stale form.
        navigator.pop();
        navigator.pushReplacement(MaterialPageRoute(
          builder: (_) => WithdrawResultScreen(
            payout: payout,
            account: account,
          ),
        ));
      },
      builder: (context, state) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: Column(
                children: [
                  Text(
                    'Withdraw',
                    style: textTheme.bodyMedium?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    amount.formatGrouped(),
                    style: textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            _Row(label: 'To', value: account.accountName),
            const Divider(height: 24),
            _Row(
              label: 'Account',
              value: '${account.bankName} ${account.maskedNumber}',
            ),
            const Divider(height: 24),
            const _Row(label: 'Fee', value: 'Free'),
            const SizedBox(height: 28),
            CustomButton.primary(
              text: state.isSubmitting ? 'Sending…' : 'Confirm withdrawal',
              onPressed: state.isSubmitting
                  ? null
                  : () => context.read<WalletBloc>().add(
                        WithdrawalRequested(
                          amount: amount,
                          account: account,
                        ),
                      ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: state.isSubmitting
                    ? null
                    : () => Navigator.of(context).pop(),
                child: Text(
                  'Cancel',
                  style: textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
