import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/config/legal_documents.dart';
import 'package:nelo/models/legal_document.dart';
import 'package:nelo/services/legal_handbook.dart';

/// Serves the real handbook off disk.
///
/// Pointless to test the slicer against a fake: the thing that will actually
/// break is a document naming a part the handbook does not have, and only the
/// real file can catch that.
class _FileBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = await File(key).readAsBytes();
    return ByteData.view(bytes.buffer);
  }
}

void main() {
  late LegalHandbook handbook;

  setUp(() => handbook = LegalHandbook(bundle: _FileBundle()));

  test('the handbook splits into its twenty parts', () async {
    final parts = await handbook.parts();

    expect(parts, hasLength(20));
    expect(parts.keys, contains('I'));
    expect(parts.keys, contains('XX'));
  });

  test('a part keeps its own text and none of the next one', () async {
    final parts = await handbook.parts();

    expect(parts['XI'], contains('PRIVACY POLICY'));
    expect(parts['XI'], isNot(contains('COOKIE POLICY')),
        reason: 'a part must stop at the next PART marker');
  });

  test('the PART marker itself is dropped', () async {
    final parts = await handbook.parts();

    expect(parts['II'], isNot(startsWith('# PART')));
    expect(parts['II'], contains('TERMS AND CONDITIONS'));
  });

  // The one that matters. A typo in a document's part list would silently
  // drop a whole policy out of what someone is asked to agree to.
  for (final document in const [
    kUserTerms,
    kBusinessTerms,
    kUserPrivacy,
    kBusinessPrivacy,
  ]) {
    test('${document.id} names only parts the handbook has', () async {
      expect(await handbook.missingParts(document), isEmpty);
    });

    test('${document.id} renders real text', () async {
      final markdown = await handbook.markdownFor(document);

      expect(markdown.length, greaterThan(1000));
      expect(markdown.trim(), isNotEmpty);
    });
  }

  test('customer terms exclude business-only parts', () async {
    final markdown = await handbook.markdownFor(kUserTerms);

    expect(markdown, isNot(contains('BUSINESS AGREEMENT')),
        reason: 'padding a consent with clauses that do not apply to the '
            'person signing is how consent stops meaning anything');
  });

  test('business terms include the business agreement', () async {
    final markdown = await handbook.markdownFor(kBusinessTerms);

    expect(markdown, contains('BUSINESS AGREEMENT'));
  });

  test('each side is asked for exactly two documents', () {
    expect(legalDocumentsFor(LegalAudience.user), hasLength(2));
    expect(legalDocumentsFor(LegalAudience.business), hasLength(2));
  });

  test('document ids are unique — a consent record points at one thing', () {
    final ids = [kUserTerms, kBusinessTerms, kUserPrivacy, kBusinessPrivacy]
        .map((document) => document.id)
        .toSet();

    expect(ids, hasLength(4));
  });

  test('privacy asks for consent, terms ask for agreement', () {
    expect(kUserPrivacy.consentLabel, contains('consent'));
    expect(kBusinessPrivacy.consentLabel, contains('consent'));
    expect(kUserTerms.consentLabel, contains('agree'));
    expect(kBusinessTerms.consentLabel, contains('agree'));
  });

  test('an unknown part is skipped, not thrown on', () async {
    const broken = LegalDocument(
      id: 'terms.broken',
      title: 'Broken',
      summary: '',
      audience: LegalAudience.user,
      parts: ['II', 'NOPE'],
      consentLabel: '',
      acceptLabel: '',
    );

    expect(await handbook.markdownFor(broken), contains('TERMS AND CONDITIONS'));
    expect(await handbook.missingParts(broken), ['NOPE']);
  });

  group('part parsing', () {
    test('text before the first PART marker is ignored', () {
      final parts = LegalHandbook.parseParts(
        'preamble\n\n# PART I\n\nbody\n',
      );

      expect(parts.keys, ['I']);
      expect(parts['I'], 'body');
    });

    test('only true PART headings split the text', () {
      final parts = LegalHandbook.parseParts(
        '# PART I\n\n## 1.1 Not a part\n\n# PART II\n\nsecond\n',
      );

      expect(parts.keys, ['I', 'II']);
      expect(parts['I'], contains('1.1 Not a part'));
    });
  });
}
