import 'package:equatable/equatable.dart';

/// Where a payout lands.
///
/// A withdrawal moves a customer's own earnings to their own account — this
/// is not a transfer to a third party, so there is no "recipient" concept.
class BankAccount extends Equatable {
  final String accountName;
  final String accountNumber;
  final String bankName;

  const BankAccount({
    required this.accountName,
    required this.accountNumber,
    required this.bankName,
  });

  /// Last four digits, for display: "••••6789".
  String get maskedNumber {
    if (accountNumber.length < 4) return accountNumber;
    return '••••${accountNumber.substring(accountNumber.length - 4)}';
  }

  @override
  List<Object?> get props => [accountName, accountNumber, bankName];
}
