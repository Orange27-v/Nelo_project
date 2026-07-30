import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/config/legal_documents.dart';
import 'package:nelo/models/session.dart';

/// The version gate on the terms screens.
///
/// The app bundles the legal text and the server stamps its own version when
/// acceptance is recorded, so the two can drift. Left unchecked, a stale build
/// would write down that somebody agreed to a version of the terms it never
/// displayed — which is exactly the record that would matter in a dispute, and
/// exactly the one that would be wrong.
void main() {
  test('a matching version lets the funnel run', () {
    expect(_session(legalVersion: kLegalVersion).needsAppUpdateForTerms,
        isFalse);
  });

  test('a server ahead of the app stops the funnel', () {
    expect(_session(legalVersion: '99.0').needsAppUpdateForTerms, isTrue);
  });

  test('a server that sent nothing does not lock anybody out', () {
    // An older server, or a payload that lost the field. Refusing consent for
    // everybody on the strength of a missing key would be worse than the drift
    // it is meant to prevent.
    expect(_session().needsAppUpdateForTerms, isFalse);
  });

  test('the version survives a copyWith', () {
    final session = _session(legalVersion: '99.0');

    expect(session.copyWith(nextStep: OnboardingStep.done).legalVersion,
        '99.0');
  });
}

Session _session({String? legalVersion}) => Session(
      user: const SessionUser(id: 1, phone: '+2348031234567'),
      profile: SessionProfile.customer,
      nextStep: OnboardingStep.terms,
      legalVersion: legalVersion,
    );
