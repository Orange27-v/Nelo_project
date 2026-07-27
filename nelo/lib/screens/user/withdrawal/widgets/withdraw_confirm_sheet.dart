import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_event.dart';
import 'package:nelo/models/bank_account.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/withdrawal/withdraw_result_screen.dart';

/// Last look before the money moves.
///
/// A sheet rather than a full review screen — there are only three facts to
/// check, and keeping the amount screen behind it means correcting a typo is
/// one tap, not a back-navigation.
class WithdrawConfirmSheet extends StatefulWidget {
  final double amount;
  final BankAccount account;

  const WithdrawConfirmSheet({
    super.key,
    required this.amount,
    required this.account,
  });

  static void show({
    required BuildContext context,
    required double amount,
    required BankAccount account,
  }) {
    AppBottomSheet.show(
      context: context,
      child: WithdrawConfirmSheet(amount: amount, account: account),
    );
  }

  @override
  State<WithdrawConfirmSheet> createState() => _WithdrawConfirmSheetState();
}

class _WithdrawConfirmSheetState extends State<WithdrawConfirmSheet> {
  bool _isSubmitting = false;

  Future<void> _confirm() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final navigator = Navigator.of(context);
    final wallet = context.read<WalletBloc>();
    final reference = 'NLO${DateTime.now().millisecondsSinceEpoch}';

    // Stands in for the Paystack transfer call.
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;

    wallet.add(WithdrawalRequested(
      amount: widget.amount,
      reference: reference,
    ));

    // Close the sheet, then replace the amount screen with the result so
    // Back from the receipt lands on the wallet, not a stale form.
    navigator.pop();
    navigator.pushReplacement(MaterialPageRoute(
      builder: (_) => WithdrawResultScreen(
        amount: widget.amount,
        account: widget.account,
        reference: reference,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Padding(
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
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  NumberFormat.currency(symbol: '₦', decimalDigits: 2)
                      .format(widget.amount),
                  style: textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          _row(context, 'To', widget.account.accountName),
          const Divider(height: 24),
          _row(
            context,
            'Account',
            '${widget.account.bankName} ${widget.account.maskedNumber}',
          ),
          const Divider(height: 24),
          _row(context, 'Fee', 'Free'),
          const Divider(height: 24),
          _row(context, 'Arrives', 'Within 10 minutes'),
          const SizedBox(height: 28),
          CustomButton.primary(
            text: _isSubmitting ? 'Sending...' : 'Confirm withdrawal',
            onPressed: _isSubmitting ? null : _confirm,
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed:
                  _isSubmitting ? null : () => Navigator.of(context).pop(),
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
    );
  }

  Widget _row(BuildContext context, String label, String value) {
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
