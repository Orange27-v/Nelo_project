import 'package:nelo/models/bank_account.dart';
import 'package:nelo/screens/headers/headers.dart';

/// Confirmation and receipt in one screen.
///
/// The old flow had a status screen and then a separate 13-field receipt
/// screen built around sender/recipient pairs. A payout to your own account
/// has four facts worth keeping, so they live here.
class WithdrawResultScreen extends StatelessWidget {
  final double amount;
  final BankAccount account;
  final String reference;

  const WithdrawResultScreen({
    super.key,
    required this.amount,
    required this.account,
    required this.reference,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const SizedBox(height: 48),
                    const _SuccessCheck(),
                    const SizedBox(height: 24),
                    Text(
                      'Withdrawal sent',
                      style: textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${NumberFormat.currency(symbol: '₦', decimalDigits: 2).format(amount)} '
                      'is on its way to ${account.bankName} '
                      '${account.maskedNumber}.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius:
                            BorderRadius.circular(kDefaultBorderRadius),
                        border: Border.all(
                            color: theme.colorScheme.outlineVariant),
                      ),
                      child: Column(
                        children: [
                          _row(context, 'Amount',
                              NumberFormat.currency(symbol: '₦', decimalDigits: 2)
                                  .format(amount)),
                          const Divider(height: 24),
                          _row(context, 'To', account.accountName),
                          const Divider(height: 24),
                          _row(context, 'Account',
                              '${account.bankName} ${account.maskedNumber}'),
                          const Divider(height: 24),
                          _row(context, 'Date',
                              DateFormat('d MMM yyyy, h:mm a').format(now)),
                          const Divider(height: 24),
                          _row(context, 'Reference', reference,
                              copyable: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline,
                            size: 15,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.5)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Banks occasionally take longer. If it has not '
                            'arrived in an hour, quote the reference to support.',
                            style: textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: CustomButton.primary(
                text: 'Done',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value,
      {bool copyable = false}) {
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
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (copyable) ...[
                const SizedBox(width: 6),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: value));
                    CustomSnackBar.show(
                      context,
                      message: 'Reference copied',
                      contentType: ContentType.success,
                    );
                  },
                  child: const Icon(Icons.copy_rounded,
                      size: 15, color: kPrimaryColor),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// The success checkmark.
///
/// Plays `assets/animations/checkmark_animation.json` when that file is a
/// valid Lottie. It currently is not — the shipped file is an S3 "Access
/// Denied" XML error page saved with a .json extension — so the builder
/// falls back to a check drawn in Flutter. Replace the asset with a real
/// Lottie and this starts using it with no code change.
class _SuccessCheck extends StatelessWidget {
  const _SuccessCheck();

  static const _asset = 'assets/animations/checkmark_animation.json';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 120,
      child: Lottie.asset(
        _asset,
        repeat: false,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => const _DrawnCheck(),
      ),
    );
  }
}

/// Fallback: a check that scales and settles, so the success screen still
/// feels animated without depending on an asset.
class _DrawnCheck extends StatelessWidget {
  const _DrawnCheck();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 550),
      curve: Curves.elasticOut,
      builder: (context, value, child) => Transform.scale(
        scale: value.clamp(0.0, 1.2),
        child: child,
      ),
      child: Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          color: kPrimaryColor.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check_rounded, color: kPrimaryColor, size: 48),
      ),
    );
  }
}
