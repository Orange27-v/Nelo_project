import 'package:nelo/models/legal_document.dart';

/// Path of the handbook, registered as an asset in pubspec.yaml.
///
/// Lives under assets/ because the app displays it to customers, and Flutter
/// can only ship assets from inside the package — a path into ../reference/
/// is not loadable at runtime. There is still exactly one copy: the working
/// notes in reference/ are about the product, this is the text people agree
/// to, and two copies of a legal text is two texts.
const String kLegalHandbookAsset = 'assets/legal/term_policies_conditions.md';

/// Bump on every substantive change to the handbook. Recorded against each
/// acceptance, and the trigger for re-consent.
const String kLegalVersion = '1.1';

/// Customer terms.
///
/// Deliberately excludes the business-only parts. A customer should not be
/// asked to accept advertising standards or payment-processor terms that do
/// not apply to them — padding a consent with irrelevant clauses is how
/// consent stops meaning anything.
const LegalDocument kUserTerms = LegalDocument(
  id: 'terms.user',
  title: 'Terms and Conditions',
  summary: 'How syncing works, how rewards are earned, and what we each owe '
      'the other.',
  audience: LegalAudience.user,
  parts: ['I', 'II', 'III', 'V', 'VI', 'VII', 'X', 'XIV', 'XIII', 'XX'],
  consentLabel: 'I have read and agree to the Terms and Conditions.',
  acceptLabel: 'Agree and continue',
);

/// Merchant terms.
const LegalDocument kBusinessTerms = LegalDocument(
  id: 'terms.business',
  title: 'Terms and Conditions',
  summary: 'What you pay, what you may send, and the standards your campaigns '
      'must meet.',
  audience: LegalAudience.business,
  parts: [
    'I',
    'II',
    'IV',
    'VI',
    'VII',
    'VIII',
    'IX',
    'XIV',
    'XVII',
    'XIX',
    'XIII',
    'XX',
  ],
  consentLabel: 'I have read and agree to the Terms and Conditions.',
  acceptLabel: 'Agree and continue',
);

/// Customer privacy policy.
///
/// Consent, not agreement — the checkbox says so. Under the NDPA consent must
/// be a positive act, freely given and revocable, and the wording here should
/// keep matching that even if the terms wording changes.
const LegalDocument kUserPrivacy = LegalDocument(
  id: 'privacy.user',
  title: 'Privacy Policy',
  summary: 'What we collect, why we hold it, who sees it, and how to have it '
      'deleted.',
  audience: LegalAudience.user,
  parts: ['XI', 'IX', 'XV', 'XVI'],
  consentLabel: 'I consent to my data being handled as described.',
  acceptLabel: 'Give consent',
);

/// Business privacy policy.
const LegalDocument kBusinessPrivacy = LegalDocument(
  id: 'privacy.business',
  title: 'Privacy Policy',
  summary: 'What we collect about your business, and your duties towards the '
      'customer data you receive.',
  audience: LegalAudience.business,
  parts: ['XI', 'XV', 'XVI', 'XVII', 'XIX'],
  consentLabel: 'I consent to data being handled as described.',
  acceptLabel: 'Give consent',
);

/// Everything a given side must accept, in the order it is presented.
List<LegalDocument> legalDocumentsFor(LegalAudience audience) {
  return audience == LegalAudience.user
      ? const [kUserTerms, kUserPrivacy]
      : const [kBusinessTerms, kBusinessPrivacy];
}
