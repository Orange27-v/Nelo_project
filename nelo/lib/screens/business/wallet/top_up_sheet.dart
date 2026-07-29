import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/wallet/business_wallet_bloc.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/screens/headers/headers.dart';

/// Add funds.
///
/// The amount is chosen in whole syncs as well as in naira, because that is
/// the unit a merchant actually thinks in — "twenty more customers", not
/// "₦720". The sync price comes from the wallet payload rather than a constant
/// compiled into the app, so a price change does not need a release.
///
/// Nothing here credits anything. Checkout opens in a browser and the balance
/// moves when Paystack's webhook confirms the money — a merchant returning
/// from the page proves nothing, since they may simply have closed it.
class TopUpSheet extends StatefulWidget {
  const TopUpSheet({super.key});

  static void show(BuildContext context) {
    AppBottomSheet.show(context: context, child: const TopUpSheet());
  }

  @override
  State<TopUpSheet> createState() => _TopUpSheetState();
}

class _TopUpSheetState extends State<TopUpSheet> {
  final _controller = TextEditingController();

  Money _amount = Money.zero;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final digits = _controller.text.replaceAll(RegExp(r'[^0-9]'), '');

      setState(() {
        _amount =
            digits.isEmpty ? Money.zero : Money.fromNaira(int.parse(digits));
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setAmount(Money value) {
    final text = NumberFormat.decimalPattern().format(value.kobo ~/ 100);

    _controller.text = text;
    _controller.selection = TextSelection.collapsed(offset: text.length);
  }

  Future<void> _openCheckout(String url) async {
    final uri = Uri.tryParse(url);

    if (uri == null) return;

    // External application, not an in-app view: this is a card form, and it
    // belongs in the browser the merchant trusts rather than one we drew.
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

    if (!opened && mounted) {
      AppToast.show(
        context,
        message: 'Could not open checkout. Nothing has been charged.',
        type: ToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<BusinessWalletBloc, BusinessWalletState>(
      listenWhen: (previous, current) =>
          current.checkout != null && previous.checkout != current.checkout,
      listener: (context, state) {
        final url = state.checkout?.authorizationUrl;

        Navigator.of(context).pop();

        if (url != null) _openCheckout(url);
      },
      builder: (context, state) {
        final price = state.wallet.syncPrice;
        final syncs = price.isZero ? 0 : _amount.countOf(price);

        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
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
              Text(
                'Add funds',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Each sync costs ${price.formatGrouped()}. Funds are spent as '
                'customers accept, and are never paid back out.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _controller,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  prefixText: '₦ ',
                  hintText: 'Amount',
                  filled: true,
                  fillColor: theme.colorScheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kDefaultBorderRadius),
                  ),
                ),
              ),
              if (syncs > 0) ...[
                const SizedBox(height: 8),
                Text(
                  'About $syncs sync${syncs == 1 ? '' : 's'}.',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final packs in const [10, 25, 50, 100])
                    if (!price.isZero)
                      ActionChip(
                        label: Text('$packs syncs'),
                        onPressed: () => _setAmount(price * packs),
                      ),
                ],
              ),
              const SizedBox(height: 24),
              CustomButton.primary(
                text: state.isSubmitting
                    ? 'Opening checkout…'
                    : 'Continue to payment',
                onPressed: _amount.isPositive && !state.isSubmitting
                    ? () => context
                        .read<BusinessWalletBloc>()
                        .add(TopUpStarted(_amount))
                    : null,
              ),
              const SizedBox(height: 8),
              Text(
                'Your balance updates once your bank confirms the payment. '
                'That can take a moment after you return.',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
