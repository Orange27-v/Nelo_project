import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/models/wallet.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/withdrawal/widgets/bank_account_sheet.dart';
import 'package:nelo/screens/user/withdrawal/widgets/withdraw_confirm_sheet.dart';

/// Withdraw earnings to your own bank account.
///
/// Layout follows reference/image.png: an amount panel holding the label,
/// the figure and the balance, then presets and the destination. Entry uses
/// the system keyboard, so paste and hardware keyboards keep working.
class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  final _controller = TextEditingController();

  /// Whole naira, held as [Money] so nothing on this screen ever touches a
  /// float. The field only accepts digits, so there are no kobo to lose.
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

    // The bounds and the balance are the server's, so the screen cannot open
    // against numbers that were true when the app started.
    context.read<WalletBloc>().add(const WalletRequested(silent: true));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Input formatters only run on typing, so a preset has to format its own
  /// value or "5000" would appear next to a typed "5,000".
  void _setAmount(Money value) {
    final text = NumberFormat.decimalPattern().format(value.kobo ~/ 100);
    _controller.text = text;
    _controller.selection = TextSelection.collapsed(offset: text.length);
  }

  /// Null when the amount is acceptable. An empty field is not an error —
  /// the button is simply disabled.
  ///
  /// Every bound here is re-checked on the server, so this is courtesy rather
  /// than enforcement: it saves a round trip to be told something the screen
  /// already knew.
  String? _validationError(WalletState state) {
    if (_amount.isZero) return null;

    final summary = state.summary;

    if (_amount < summary.minWithdrawal) {
      return 'Minimum withdrawal is ${summary.minWithdrawal.formatGrouped()}';
    }
    if (_amount > summary.maxWithdrawal) {
      return 'Maximum per withdrawal is ${summary.maxWithdrawal.formatGrouped()}';
    }
    if (_amount > summary.available) {
      return 'You only have ${summary.available.formatGrouped()} available';
    }

    return null;
  }

  bool _canWithdraw(WalletState state) =>
      _amount.isPositive &&
      _validationError(state) == null &&
      state.hasPayoutAccount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<WalletBloc, WalletState>(
      builder: (context, state) {
        final error = _validationError(state);

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: CustomAppBar(
            title: 'Withdraw',
            showBackButton: true,
            onBackButtonPressed: () => Navigator.of(context).pop(),
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _AmountPanel(
                        controller: _controller,
                        state: state,
                        hasError: error != null,
                      ),
                      const SizedBox(height: 10),
                      // One line that does double duty: the limits until
                      // something is wrong, then the reason it is wrong.
                      Center(
                        child: Text(
                          error ??
                              '${state.summary.minWithdrawal.formatGrouped()} – '
                                  '${state.summary.maxWithdrawal.formatGrouped()} '
                                  'per withdrawal · No fees',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: error != null
                                ? Colors.red
                                : theme.colorScheme.onSurface
                                    .withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      _PresetGrid(summary: state.summary, onSelect: _setAmount),
                      const SizedBox(height: 22),
                      Text(
                        'Sends to',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      _DestinationRow(state: state),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: CustomButton.primary(
                    text: _amount.isPositive
                        ? 'Withdraw ${_amount.formatGrouped()}'
                        : 'Withdraw',
                    onPressed: _canWithdraw(state)
                        ? () => WithdrawConfirmSheet.show(
                              context: context,
                              amount: _amount,
                              account: state.payoutAccount!,
                            )
                        : null,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Groups digits as you type: 5000 becomes 5,000.
class _ThousandsFormatter extends TextInputFormatter {
  static final _format = NumberFormat.decimalPattern();

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return newValue.copyWith(text: '');

    final formatted = _format.format(int.parse(digits));
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Label, figure and balance in one panel.
///
/// The ₦ is set small and raised against the digits rather than pinned to
/// the field edge, so the symbol and the number read as a single figure.
/// A centred [TextField] with a `prefixText` would strand the symbol at the
/// left margin, so the symbol and an intrinsically-sized field are centred
/// together instead.
class _AmountPanel extends StatelessWidget {
  final TextEditingController controller;
  final WalletState state;
  final bool hasError;

  const _AmountPanel({
    required this.controller,
    required this.state,
    required this.hasError,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEmpty = controller.text.isEmpty;

    // No panel fill: the figure sits directly on the page. An invalid amount
    // is signalled by colouring the digits rather than boxing them, since
    // there is no longer a container to outline.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 20),
      child: Column(
        children: [
          Text(
            'Enter amount',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '₦',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: hasError
                        ? Colors.red
                        : theme.colorScheme.onSurface
                            .withValues(alpha: isEmpty ? 0.3 : 0.6),
                  ),
                ),
              ),
              const SizedBox(width: 2),
              IntrinsicWidth(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 28),
                  child: TextField(
                    controller: controller,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [_ThousandsFormatter()],
                    textAlign: TextAlign.left,
                    cursorColor: kPrimaryColor,
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      height: 1.05,
                      color: hasError ? Colors.red : null,
                    ),
                    decoration: InputDecoration(
                      hintText: '0',
                      hintStyle: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        height: 1.05,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.25),
                      ),
                      // The app-wide inputDecorationTheme fills fields with
                      // white; the amount sits on the page, so opt out.
                      filled: false,
                      isDense: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Available : ${state.summary.available.formatGrouped()}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          if (state.summary.pending.isPositive) ...[
            const SizedBox(height: 4),
            Text(
              '${state.summary.pending.formatGrouped()} clears once each connection '
              'has held for its window',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Three-column preset grid. Only offers amounts that would be accepted.
///
/// Bounds come from the server rather than from constants compiled into the
/// app: a chip enabled by a stale limit is a withdrawal the customer is
/// invited to make and then refused for.
class _PresetGrid extends StatelessWidget {
  final WalletSummary summary;
  final ValueChanged<Money> onSelect;

  const _PresetGrid({required this.summary, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final presets = [1000, 2000, 5000, 10000, 20000]
        .map(Money.fromNaira)
        .where((value) =>
            value <= summary.available && value <= summary.maxWithdrawal)
        .toList(growable: false);

    final maxWithdrawable = summary.available < summary.maxWithdrawal
        ? summary.available
        : summary.maxWithdrawal;

    final showAll = maxWithdrawable >= summary.minWithdrawal;

    if (presets.isEmpty && !showAll) return const SizedBox.shrink();

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.6,
      children: [
        ...presets.map(
          (value) =>
              _Chip(label: value.formatGrouped(), onTap: () => onSelect(value)),
        ),
        if (showAll)
          _Chip(
            label: summary.available <= summary.maxWithdrawal ? 'All' : 'Max',
            emphasised: true,
            onTap: () => onSelect(maxWithdrawable),
          ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool emphasised;

  const _Chip({
    required this.label,
    required this.onTap,
    this.emphasised = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: emphasised
              ? kPrimaryColor.withValues(alpha: 0.1)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: emphasised
                ? kPrimaryColor.withValues(alpha: 0.4)
                : theme.colorScheme.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: emphasised ? kPrimaryColor : theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

/// The payout account, or a prompt to add one.
class _DestinationRow extends StatelessWidget {
  final WalletState state;

  const _DestinationRow({required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final account = state.payoutAccount;

    return InkWell(
      onTap: () => BankAccountSheet.show(context),
      borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(kDefaultBorderRadius),
          border: Border.all(
            color: account == null
                ? kPrimaryColor.withValues(alpha: 0.4)
                : theme.colorScheme.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: kPrimaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.account_balance_outlined,
                  color: kPrimaryColor, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: account == null
                  ? Text(
                      'Add your bank account',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: kPrimaryColor,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${account.bankName} ${account.maskedNumber}',
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          account.accountName,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
            ),
            Text(
              account == null ? 'Add' : 'Change',
              style: theme.textTheme.bodySmall?.copyWith(
                color: kPrimaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
