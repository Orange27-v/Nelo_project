import 'package:equatable/equatable.dart';

/// Which side of the marketplace a document is written for.
///
/// The same policy reads differently depending on who is agreeing: a customer
/// consents to being reached and rewarded, a business agrees to pay and to
/// message responsibly. Keeping them apart means neither side is asked to
/// accept obligations that are not theirs.
enum LegalAudience { user, business }

/// One presentable legal document, assembled from parts of the handbook.
///
/// The handbook (`term_policies_conditions.md`) is the single source of
/// truth. A document is a *view* over it — a list of parts plus the wording
/// of the consent — so the text can never drift from the handbook, because
/// there is only ever one copy of it.
class LegalDocument extends Equatable {
  const LegalDocument({
    required this.id,
    required this.title,
    required this.summary,
    required this.audience,
    required this.parts,
    required this.consentLabel,
    required this.acceptLabel,
  });

  /// Stable key recorded against an acceptance. Never reuse or rename one:
  /// a consent record that points at a renamed id proves nothing.
  final String id;

  final String title;

  /// Plain-language line above the text, so someone who will not read 300
  /// clauses still knows what they are agreeing to.
  final String summary;

  final LegalAudience audience;

  /// Roman numerals of the handbook parts, in reading order.
  final List<String> parts;

  /// Wording next to the checkbox. "Agree" for terms, "consent" for privacy —
  /// they are different acts and the interface should not blur them.
  final String consentLabel;

  final String acceptLabel;

  @override
  List<Object?> get props => [id, title, audience, parts];
}

/// A recorded acceptance.
///
/// Version and timestamp are the parts that matter: proving someone agreed is
/// worthless without proving *what* they agreed to and *when*.
class LegalConsent extends Equatable {
  const LegalConsent({
    required this.documentId,
    required this.version,
    required this.acceptedAt,
  });

  final String documentId;
  final String version;
  final DateTime acceptedAt;

  @override
  List<Object?> get props => [documentId, version, acceptedAt];
}
