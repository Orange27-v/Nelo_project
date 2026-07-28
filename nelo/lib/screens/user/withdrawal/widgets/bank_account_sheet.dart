import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/wallet_repository.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/models/wallet.dart';
import 'package:nelo/screens/headers/headers.dart';

/// Set or change the payout destination.
///
/// The bank list is fetched, not shipped: a name alone cannot create a
/// transfer recipient — Paystack wants the code — and the list changes
/// whenever a bank merges or a new microfinance bank is licensed.
///
/// The account name is never typed and never guessed here. The server asks
/// the bank and stores their answer, and this sheet shows what came back. A
/// name the customer supplied that does not match the number is how a payout
/// reaches a stranger.
class BankAccountSheet extends StatefulWidget {
  const BankAccountSheet({super.key});

  static void show(BuildContext context) {
    AppBottomSheet.show(context: context, child: const BankAccountSheet());
  }

  @override
  State<BankAccountSheet> createState() => _BankAccountSheetState();
}

class _BankAccountSheetState extends State<BankAccountSheet> {
  final _accountNumber = TextEditingController();

  List<Bank> _banks = const [];
  Bank? _bank;

  bool _isLoadingBanks = true;
  bool _isSaving = false;

  String? _error;
  PayoutAccount? _saved;

  @override
  void initState() {
    super.initState();
    _accountNumber.addListener(() => setState(() => _error = null));
    _loadBanks();
  }

  @override
  void dispose() {
    _accountNumber.dispose();
    super.dispose();
  }

  Future<void> _loadBanks() async {
    try {
      final banks = await context.read<WalletRepository>().banks();

      if (mounted) {
        setState(() {
          _banks = banks;
          _isLoadingBanks = false;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _isLoadingBanks = false;
          _error = error.message;
        });
      }
    }
  }

  bool get _canSave =>
      _bank != null && _accountNumber.text.trim().length == 10 && !_isSaving;

  Future<void> _save() async {
    final bank = _bank;
    if (bank == null) return;

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final account = await context.read<WalletRepository>().addBankAccount(
            accountNumber: _accountNumber.text.trim(),
            bank: bank,
          );

      if (!mounted) return;

      // The list behind this sheet has to know about the new destination
      // before the withdraw screen reads it.
      context.read<WalletBloc>().add(const WalletRequested(silent: true));

      setState(() {
        _isSaving = false;
        _saved = account;
      });
    } on ApiException catch (error) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
        _error = switch (error) {
          UpstreamException() =>
            'Your bank could not confirm that number. Check it and try again.',
          ValidationException() => error.message,
          NetworkException() => 'No connection. Nothing was saved.',
          _ => error.message,
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final saved = _saved;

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
          if (saved != null) ...[
            _Confirmed(account: saved),
            const SizedBox(height: 24),
            CustomButton.primary(
              text: 'Done',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ] else ...[
            Text(
              'Where should we send it?',
              style:
                  textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Payouts go to an account in your own name. We check the name '
              'with your bank before saving it.',
              style: textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 24),
            if (_isLoadingBanks)
              const Center(child: CircularProgressIndicator())
            else
              DropdownButtonFormField<Bank>(
                initialValue: _bank,
                isExpanded: true,
                hint: const Text('Select bank'),
                decoration:
                    _fieldDecoration(theme, Icons.account_balance_outlined),
                items: _banks
                    .map((bank) => DropdownMenuItem(
                          value: bank,
                          child: Text(
                            bank.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(growable: false),
                onChanged: (value) => setState(() {
                  _bank = value;
                  _error = null;
                }),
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
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            CustomButton.primary(
              text: _isSaving ? 'Checking with your bank…' : 'Save account',
              onPressed: _canSave ? _save : null,
            ),
          ],
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(
    ThemeData theme,
    IconData icon, {
    String? hint,
  }) =>
      InputDecoration(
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

/// The bank's answer, shown back.
///
/// This is the check: if the name is not theirs, the number is wrong, and it
/// is far better to find that out here than after a payout has left.
class _Confirmed extends StatelessWidget {
  const _Confirmed({required this.account});

  final PayoutAccount account;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Account saved',
          style:
              theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: kPrimaryColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(kDefaultBorderRadius),
          ),
          child: Row(
            children: [
              const Icon(Icons.check_circle, color: kPrimaryColor, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.accountName,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${account.bankName} · ${account.maskedNumber}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'If that is not your name, the account number is wrong. Add it again '
          'before withdrawing.',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }
}
