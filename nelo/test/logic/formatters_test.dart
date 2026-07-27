import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:nelo/utils/formatters.dart';

void main() {
  group('formatTransactionTimeOrDate', () {
    test('returns time when transaction date is today', () {
      final today = DateTime.now();
      final dateStr = DateFormat('yyyy-MM-dd').format(today);
      final transaction = {
        'date': dateStr,
        'time': '02:30 PM',
      };

      expect(formatTransactionTimeOrDate(transaction), equals('02:30 PM'));
    });

    test('returns date (not time) when transaction date is old', () {
      final oldDate = DateTime(2026, 5, 15);
      final dateStr = DateFormat('yyyy-MM-dd').format(oldDate);
      final transaction = {
        'date': dateStr,
        'time': '10:00 AM',
      };

      expect(formatTransactionTimeOrDate(transaction), equals('15 May'));
    });

    test('falls back to raw time if date is missing or invalid', () {
      final transaction = {
        'date': '',
        'time': '09:15 AM',
      };

      expect(formatTransactionTimeOrDate(transaction), equals('09:15 AM'));
    });
  });
}
