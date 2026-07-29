import 'package:nelo/models/wallet.dart';
import 'package:nelo/screens/headers/headers.dart';

/// What actually happened, and the receipt.
///
/// This screen used to show a green tick and "Withdrawal sent" whatever came
/// back. It does not any more: above the auto-approve threshold a payout waits
/// for a person to look at it, and telling somebody their money is on its way
/// when nobody has started sending it is the kind of small lie that costs a
/// support call and a lot of trust.
class WithdrawResultScreen extends StatelessWidget {
  const WithdrawResultScreen({
    super.key,
    required this.payout,
    required this.account,
  });

  final PayoutRequest payout;
  final PayoutAccount account;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final now = DateTime.now();

    final (title, body) = payout.underReview
        ? (
            'Withdrawal received',
            '${payout.amount.formatGrouped()} is being checked before it is sent to '
                '${account.bankName} ${account.maskedNumber}. Larger '
                'withdrawals get a second look — you will be told as soon as '
                'it goes.',
          )
        : (
            'Withdrawal sent',
            '${payout.amount.formatGrouped()} is on its way to ${account.bankName} '
                '${account.maskedNumber}.',
          );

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
                    if (payout.underReview)
                      const _UnderReviewMark()
                    else
                      const _SuccessCheck(),
                    const SizedBox(height: 24),
                    Text(
                      title,
                      style: textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      body,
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
                        border:
                            Border.all(color: theme.colorScheme.outlineVariant),
                      ),
                      child: Column(
                        children: [
                          _Row(
                            label: 'Amount',
                            value: payout.amount.formatGrouped(),
                          ),
                          const Divider(height: 24),
                          _Row(label: 'To', value: account.accountName),
                          const Divider(height: 24),
                          _Row(
                            label: 'Account',
                            value:
                                '${account.bankName} ${account.maskedNumber}',
                          ),
                          const Divider(height: 24),
                          _Row(
                            label: 'Date',
                            value:
                                DateFormat('d MMM yyyy, h:mm a').format(now),
                          ),
                          const Divider(height: 24),
                          // The server's own reference. Support can find the
                          // payout from this; a locally generated string
                          // could not be looked up anywhere.
                          _Row(
                            label: 'Reference',
                            value: payout.reference,
                            copyable: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 15,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.5),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            payout.underReview
                                ? 'Checks are usually done the same working '
                                    'day. Quote the reference if you need to '
                                    'ask about it.'
                                : 'Banks occasionally take longer. If it has '
                                    'not arrived in an hour, quote the '
                                    'reference to support.',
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
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    this.copyable = false,
  });

  final String label;
  final String value;
  final bool copyable;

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
                    AppToast.show(
                      context,
                      message: 'Reference copied',
                      type: ToastType.success,
                    );
                  },
                  child: const Icon(
                    Icons.copy_rounded,
                    size: 15,
                    color: kPrimaryColor,
                  ),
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

/// Deliberately not a tick.
///
/// Nothing has been sent yet, and the mark has to say so at a glance — this is
/// the one place where a satisfying green check would be actively misleading.
class _UnderReviewMark extends StatelessWidget {
  const _UnderReviewMark();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 88,
      height: 88,
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.hourglass_bottom_rounded,
        color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
        size: 44,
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
