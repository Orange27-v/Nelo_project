import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/models/money.dart';

/// Money must behave exactly as `App\Support\Money` does on the server.
///
/// Anything these two disagree about becomes a balance that reads differently
/// in the app than in the ledger, which is the one discrepancy a customer will
/// always notice and never forgive.
void main() {
  group('parsing', () {
    test('reads whole naira and decimal strings', () {
      expect(Money.fromNaira(25).kobo, 2500);
      expect(Money.fromNaira('25').kobo, 2500);
      expect(Money.fromNaira('25.5').kobo, 2550);
      expect(Money.fromNaira('25.50').kobo, 2550);
      expect(Money.fromNaira('0.01').kobo, 1);
    });

    test('refuses a double, because that is the bug it exists to prevent', () {
      expect(() => Money.fromNaira(25.5), throwsArgumentError);
    });

    test('refuses something that is not an amount', () {
      for (final input in ['25.555', '₦25', 'twenty five', '', '1,500']) {
        expect(
          () => Money.fromNaira(input),
          throwsA(isA<FormatException>()),
          reason: '"$input" is not an amount',
        );
      }
    });

    test('reads the kobo integer the API actually sends', () {
      expect(Money.fromJson(2500), Money.fromNaira(25));
      expect(Money.fromJson('2500'), Money.fromNaira(25));
      expect(Money.fromJson(null), Money.zero);
    });

    test('handles negatives', () {
      expect(Money.fromNaira('-25.50').kobo, -2550);
      expect(Money.fromNaira('-25.50').toNaira(), '-25.50');
      expect(Money.fromNaira('-25').absolute, Money.fromNaira(25));
    });
  });

  group('arithmetic', () {
    test('does not drift the way a double would', () {
      // The double version of this loop lands on 0.9999999999999999.
      var total = Money.zero;

      for (var i = 0; i < 10; i++) {
        total += Money.fromNaira('0.10');
      }

      expect(total, Money.fromNaira(1));
    });

    test('adds, subtracts and multiplies', () {
      expect(Money.fromNaira(25) + Money.fromNaira(11), Money.fromNaira(36));
      expect(Money.fromNaira(36) - Money.fromNaira(11), Money.fromNaira(25));
      expect(Money.fromNaira(36) * 3, Money.fromNaira(108));
    });

    test('splits the sync price exhaustively, as the server does', () {
      const reward = Money.fromKobo(2500);
      const fee = Money.fromKobo(1100);
      const price = Money.fromKobo(3600);

      expect(reward + fee, price);
    });

    test('counts how many of a unit a balance covers', () {
      // The merchant wallet's "you can afford N syncs".
      expect(Money.fromNaira(1000).countOf(Money.fromNaira(36)), 27);
      expect(Money.fromNaira(20).countOf(Money.fromNaira(36)), 0);
      expect(Money.fromNaira(100).countOf(Money.zero), 0);
    });
  });

  group('comparison', () {
    test('compares by value', () {
      expect(Money.fromNaira(25) == const Money.fromKobo(2500), isTrue);
      expect(Money.fromNaira(36) > Money.fromNaira(25), isTrue);
      expect(Money.fromNaira(25) <= Money.fromNaira(25), isTrue);
      expect(Money.zero.isZero, isTrue);
      expect(Money.fromNaira(-1).isNegative, isTrue);
    });

    test('sorts', () {
      final amounts = [
        Money.fromNaira(36),
        Money.fromNaira(11),
        Money.fromNaira(25),
      ]..sort();

      expect(amounts.map((m) => m.kobo), [1100, 2500, 3600]);
    });
  });

  group('display', () {
    test('formats the way the server does', () {
      expect(Money.fromNaira(25).format(), '₦25');
      expect(Money.fromNaira('1500.50').format(), '₦1500.50');
      expect(Money.zero.format(), '₦0');
    });

    test('groups thousands for a balance card', () {
      expect(Money.fromNaira(18450).formatGrouped(), '₦18,450');
      expect(Money.fromNaira('1234567.89').formatGrouped(), '₦1,234,567.89');
      expect(Money.fromNaira(500).formatGrouped(), '₦500');
      expect(Money.fromNaira(-1500).formatGrouped(), '-₦1,500');
    });

    test('crosses the wire as kobo', () {
      expect(Money.fromNaira(25).toJson(), 2500);
    });
  });

  group('the amounts the product is built on', () {
    test('round-trip through JSON unchanged', () {
      for (final kobo in [2500, 1100, 3600, 50000, 3000000]) {
        expect(Money.fromJson(Money.fromKobo(kobo).toJson()).kobo, kobo);
      }
    });
  });
}
