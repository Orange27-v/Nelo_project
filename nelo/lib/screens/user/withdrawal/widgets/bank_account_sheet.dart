import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_event.dart';
import 'package:nelo/models/bank_account.dart';
import 'package:nelo/screens/headers/headers.dart';

/// Set or change the payout destination.
///
/// A sheet rather than a screen: adding your own account is a detour from
/// withdrawing, not a step in it. Resolving the account name is what proves
/// the number is right, so there is no "confirm the name" screen afterwards.
class BankAccountSheet extends StatefulWidget {
  const BankAccountSheet({super.key});

  static void show(BuildContext context) {
    AppBottomSheet.show(context: context, child: const BankAccountSheet());
  }

  static const List<String> banks = [
    'Access Bank',
    'First Bank',
    'GTBank',
    'Kuda',
    'Moniepoint',
    'Opay',
    'Palmpay',
    'Stanbic IBTC',
    'Sterling Bank',
    'UBA',
    'Union Bank',
    'Zenith Bank',
  ];

  @override
  State<BankAccountSheet> createState() => _BankAccountSheetState();
}

class _BankAccountSheetState extends State<BankAccountSheet> {
  final _accountNumber = TextEditingController();
  String? _bank;
  String? _resolvedName;
  bool _isResolving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _accountNumber.addListener(_onChanged);
  }

  @override
  void dispose() {
    _accountNumber.dispose();
    super.dispose();
  }

  bool get _canResolve =>
      _bank != null && _accountNumber.text.trim().length == 10;

  void _onChanged() {
    // Editing invalidates a previous lookup.
    if (_resolvedName != null || _error != null) {
      setState(() {
        _resolvedName = null;
        _error = null;
      });
    } else {
      setState(() {});
    }

    if (_canResolve) _resolve();
  }

  /// Stands in for the Paystack account-resolution call.
  Future<void> _resolve() async {
    setState(() => _isResolving = true);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    setState(() {
      _isResolving = false;
      _resolvedName = 'Chinedu Okeke';
    });
  }

  void _save() {
    final name = _resolvedName;
    if (name == null || _bank == null) return;

    context.read<WalletBloc>().add(PayoutAccountChanged(BankAccount(
          accountName: name,
          accountNumber: _accountNumber.text.trim(),
          bankName: _bank!,
        )));

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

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
            'Where should we send it?',
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Payouts go to an account in your own name.',
            style: textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 24),
          DropdownButtonFormField<String>(
            initialValue: _bank,
            isExpanded: true,
            hint: const Text('Select bank'),
            decoration: _fieldDecoration(theme, Icons.account_balance_outlined),
            items: BankAccountSheet.banks
                .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                .toList(),
            onChanged: (value) {
              setState(() => _bank = value);
              if (_canResolve) _resolve();
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _accountNumber,
            keyboardType: TextInputType.number,
            maxLength: 10,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: _fieldDecoration(
              theme,
              Icons.numbers,
              hint: '10-digit account number',
            ).copyWith(counterText: ''),
          ),
          const SizedBox(height: 12),
          if (_isResolving)
            Row(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 10),
                Text('Checking account...', style: textTheme.bodySmall),
              ],
            )
          else if (_resolvedName != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: kPrimaryColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(kDefaultBorderRadius),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle,
                      color: kPrimaryColor, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _resolvedName!,
                      style: textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            )
          else if (_error != null)
            Text(
              _error!,
              style: textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          const SizedBox(height: 24),
          CustomButton.primary(
            text: 'Save account',
            onPressed: _resolvedName == null ? null : _save,
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(ThemeData theme, IconData icon,
      {String? hint}) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: kPrimaryColor, size: 20),
      filled: true,
      fillColor: theme.colorScheme.surface,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
        borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
        borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
        borderSide: const BorderSide(color: kPrimaryColor, width: 2),
      ),
    );
  }
}
