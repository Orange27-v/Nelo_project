import 'package:equatable/equatable.dart';

/// An amount of naira, held as a whole number of kobo.
///
/// Mirrors `App\Support\Money` on the server, deliberately and exactly. The API
/// sends every amount as an integer number of kobo — `amount_kobo`,
/// `available_kobo`, `sync_price_kobo` — and this is the only thing that reads
/// them.
///
/// The reason it exists is the reason the server's version exists: ₦0.10 has no
/// exact binary representation, so a few thousand additions of a `double` drift.
/// The app used to model money as `double` naira, which was harmless while every
/// figure was invented locally and stops being harmless the moment those figures
/// are somebody's balance.
///
/// There is no constructor that takes a `double`. That is the whole point.
class Money extends Equatable implements Comparable<Money> {
  const Money._(this.kobo);

  /// Straight from the API. Every `*_kobo` field arrives here.
  const Money.fromKobo(this.kobo);

  /// The number of kobo. Arithmetic never leaves this integer.
  final int kobo;

  static const Money zero = Money._(0);

  /// Build from whole naira, or a decimal string like "1500.50".
  ///
  /// A `double` is refused by the type system rather than by a check: accepting
  /// one would reintroduce exactly the rounding this class prevents, and every
  /// caller has an exact value available.
  factory Money.fromNaira(Object naira) {
    if (naira is int) return Money._(naira * 100);

    if (naira is! String) {
      throw ArgumentError.value(
        naira,
        'naira',
        'Money takes an int or a decimal string, never a double.',
      );
    }

    if (!RegExp(r'^-?\d+(\.\d{1,2})?$').hasMatch(naira)) {
      throw FormatException('Not an amount of naira: "$naira".');
    }

    final negative = naira.startsWith('-');
    final parts = naira.replaceFirst('-', '').split('.');
    final fraction = parts.length > 1 ? parts[1].padRight(2, '0') : '00';
    final value = int.parse(parts[0]) * 100 + int.parse(fraction);

    return Money._(negative ? -value : value);
  }

  /// Reads a `*_kobo` field out of a JSON map, tolerating a null.
  factory Money.fromJson(Object? value) {
    if (value == null) return zero;
    if (value is int) return Money._(value);

    // Some JSON encoders emit large integers as strings; parse rather than
    // silently coercing through a double.
    if (value is String) return Money._(int.parse(value));

    throw ArgumentError.value(value, 'value', 'Expected an integer of kobo.');
  }

  Money operator +(Money other) => Money._(kobo + other.kobo);

  Money operator -(Money other) => Money._(kobo - other.kobo);

  /// Whole multiples only — there is no half-kobo to round into.
  Money operator *(int factor) => Money._(kobo * factor);

  Money operator -() => Money._(-kobo);

  bool operator >(Money other) => kobo > other.kobo;

  bool operator >=(Money other) => kobo >= other.kobo;

  bool operator <(Money other) => kobo < other.kobo;

  bool operator <=(Money other) => kobo <= other.kobo;

  Money get absolute => Money._(kobo.abs());

  bool get isZero => kobo == 0;

  bool get isPositive => kobo > 0;

  bool get isNegative => kobo < 0;

  /// How many of [unit] this covers — for "you can afford 27 syncs".
  int countOf(Money unit) => unit.isZero ? 0 : kobo ~/ unit.kobo;

  /// Decimal naira as a string: 2550 kobo becomes "25.50".
  String toNaira() {
    final sign = kobo < 0 ? '-' : '';
    final absolute = kobo.abs();

    return '$sign${absolute ~/ 100}.${(absolute % 100).toString().padLeft(2, '0')}';
  }

  /// "₦25" when whole, "₦25.50" when not — ungrouped.
  ///
  /// Matches `Money::format()` on the server byte for byte, so an amount reads
  /// the same in a log line here and in an admin screen there. That parity is
  /// the only reason it exists: prefer [formatGrouped] on anything a person
  /// reads, because "₦12000" on a withdraw button is a figure somebody has to
  /// count digits to trust.
  String format() {
    final naira = toNaira();

    return '₦${naira.endsWith('.00') ? naira.substring(0, naira.length - 3) : naira}';
  }

  /// Grouped for a balance card: "₦18,450".
  String formatGrouped() {
    final naira = toNaira();
    final negative = naira.startsWith('-');
    final parts = naira.replaceFirst('-', '').split('.');

    final grouped = parts[0].replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (match) => '${match[1]},',
    );

    final decimals = parts[1] == '00' ? '' : '.${parts[1]}';

    return '${negative ? '-' : ''}₦$grouped$decimals';
  }

  /// Kobo, so an amount crossing the wire cannot pick up a rounding error on
  /// the way out either.
  int toJson() => kobo;

  @override
  int compareTo(Money other) => kobo.compareTo(other.kobo);

  @override
  List<Object?> get props => [kobo];

  @override
  String toString() => format();
}
