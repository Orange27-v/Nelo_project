import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/models/nigerian_phone.dart';

/// The number is the account, so getting this wrong means nobody can sign up.
///
/// It did. `IntlPhoneField` hands back `dialCode + whatever was typed`, and
/// Nigerians write their numbers with the trunk zero — so the app sent
/// `+23408031234567` and the server rejected every signup.
void main() {
  test('normalises the string that actually broke signup', () {
    // Dial code, then a local number that still has its leading zero.
    expect(
      NigerianPhone.tryParse('+23408031234567')?.e164,
      '+2348031234567',
    );
  });

  test('accepts every shape a person or a field might produce', () {
    for (final input in [
      '08031234567', // how it is written in Nigeria
      '8031234567', // without the trunk zero
      '2348031234567', // country code, no plus
      '+2348031234567', // already E.164
      '+234 803 123 4567', // spaced
      '0803-123-4567', // punctuated
    ]) {
      expect(NigerianPhone.tryParse(input)?.e164, '+2348031234567',
          reason: 'failed on "$input"');
    }
  });

  test('refuses a prefix no Nigerian network uses', () {
    // 0800 is a toll-free range and 0914 is unallocated. Both look like
    // mobile numbers; accepting one means an OTP sent somewhere it can never
    // arrive, which costs money every time.
    expect(NigerianPhone.tryParse('08001234567'), isNull);
    expect(NigerianPhone.tryParse('09141234567'), isNull);

    // 0804 is real, and belongs in the opposite column.
    expect(NigerianPhone.tryParse('08041234567')?.e164, '+2348041234567');
  });

  test('refuses anything the wrong length', () {
    expect(NigerianPhone.tryParse('080312345'), isNull);
    expect(NigerianPhone.tryParse('080312345678'), isNull);
    expect(NigerianPhone.tryParse(''), isNull);
  });

  test('refuses letters dressed up as a number', () {
    expect(NigerianPhone.tryParse('not-a-number'), isNull);
  });

  test('is idempotent, so re-normalising cannot corrupt it', () {
    final once = NigerianPhone.tryParse('08031234567')!.e164;

    expect(NigerianPhone.tryParse(once)?.e164, once);
  });
}
