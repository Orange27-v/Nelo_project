/// Nigerian mobile numbers, in the one shape the API accepts.
///
/// Mirrors `Support\PhoneNumber` on the server. It exists because
/// `IntlPhoneField` hands back `dialCode + whatever was typed`, verbatim — and
/// Nigerians write their numbers with the national trunk zero, `0803…`. That
/// produces `+2340803…`, which is fourteen digits and not a phone number, so
/// every signup was rejected before this.
///
/// The zero is a domestic dialling convention, not part of the number. After a
/// country code it is always wrong, so stripping it is unambiguous.
class NigerianPhone {
  const NigerianPhone._(this.e164);

  /// `+2348031234567` — what the API is sent.
  final String e164;

  static const _countryCode = '234';

  /// Every prefix the network operators actually use. Kept in step with the
  /// server's list: a number this accepts and the server refuses is a signup
  /// that fails after the person has already typed everything.
  static const _mobilePrefixes = {
    '701', '702', '703', '704', '705', '706', '707', '708', '709', //
    '801', '802', '803', '804', '805', '806', '807', '808', '809',
    '810', '811', '812', '813', '814', '815', '816', '817', '818', '819',
    '901', '902', '903', '904', '905', '906', '907', '908', '909',
    '911', '912', '913', '915', '916', '917', '918',
  };

  /// Normalise anything a person or a phone field might produce.
  ///
  /// Accepts `08031234567`, `8031234567`, `2348031234567`, `+2348031234567`
  /// and the broken `+23408031234567`. Returns null when it is not a Nigerian
  /// mobile number, so the caller decides what to say about it.
  static NigerianPhone? tryParse(String input) {
    var digits = input.replaceAll(RegExp(r'\D'), '');

    // Country code first, then the trunk zero — in that order, because the
    // string that broke signup has both.
    if (digits.startsWith(_countryCode)) {
      digits = digits.substring(_countryCode.length);
    }

    if (digits.startsWith('0')) {
      digits = digits.substring(1);
    }

    if (digits.length != 10) return null;
    if (!_mobilePrefixes.contains(digits.substring(0, 3))) return null;

    return NigerianPhone._('+$_countryCode$digits');
  }

  static bool isValid(String input) => tryParse(input) != null;

  @override
  String toString() => e164;
}
