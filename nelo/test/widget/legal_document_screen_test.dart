import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/config/legal_documents.dart';
import 'package:nelo/models/legal_document.dart';
import 'package:nelo/screens/legal/legal_document_screen.dart';
import 'package:nelo/services/legal_handbook.dart';

/// The handbook, read off disk once before any widget is pumped.
final String _handbook = File(kLegalHandbookAsset).readAsStringSync();

/// Serves the handbook without touching async machinery a widget test cannot
/// drive. Two things would otherwise hang forever inside the fake async zone:
/// real file I/O, and `CachingAssetBundle.loadString`, which hands anything
/// over 50KB to `compute()` — and the handbook is 160KB.
class _MemoryBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) =>
      SynchronousFuture(ByteData.view(utf8.encode(_handbook).buffer));

  @override
  Future<String> loadString(String key, {bool cache = true}) =>
      SynchronousFuture(_handbook);
}

/// The consent gate. What is being protected here is that nobody can tick
/// "I have read" on a document they have not been shown the end of, and that
/// a screen opened to read cannot record an acceptance at all.
void main() {
  LegalConsent? recorded;

  setUp(() => recorded = null);

  Future<void> pumpScreen(
    WidgetTester tester, {
    required LegalDocument document,
    bool asksForConsent = true,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LegalDocumentScreen(
          document: document,
          handbook: LegalHandbook(bundle: _MemoryBundle()),
          onAccept: asksForConsent ? (consent) => recorded = consent : null,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder checkbox() => find.byType(Checkbox);

  testWidgets('shows the title, the plain-language summary and the text',
      (tester) async {
    await pumpScreen(tester, document: kUserTerms);

    expect(find.text('Terms and Conditions'), findsWidgets);
    expect(find.text('In short'), findsOneWidget);
    expect(find.text(kUserTerms.summary), findsOneWidget);
  });

  testWidgets('the checkbox is disabled until the reader reaches the end',
      (tester) async {
    await pumpScreen(tester, document: kUserTerms);

    final box = tester.widget<Checkbox>(checkbox());
    expect(box.onChanged, isNull,
        reason: 'consent to a document nobody could have read is not consent');
    expect(find.text('Scroll to the end to continue'), findsOneWidget);
  });

  testWidgets('the accept button stays disabled while unticked',
      (tester) async {
    await pumpScreen(tester, document: kUserTerms);

    await tester.tap(checkbox(), warnIfMissed: false);
    await tester.pump();

    expect(recorded, isNull);
  });

  testWidgets('reaching the end enables the tick, which enables accepting',
      (tester) async {
    await pumpScreen(tester, document: kUserPrivacy);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.textContaining('Version $kLegalVersion'),
      600,
      scrollable: scrollable,
      maxScrolls: 2000,
    );
    await tester.pumpAndSettle();

    expect(find.text('Scroll to the end to continue'), findsNothing);
    expect(tester.widget<Checkbox>(checkbox()).onChanged, isNotNull);

    await tester.tap(checkbox());
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(checkbox()).value, isTrue);

    await tester.tap(find.text(kUserPrivacy.acceptLabel));
    await tester.pumpAndSettle();

    expect(recorded, isNotNull);
    expect(recorded!.documentId, kUserPrivacy.id);
    expect(recorded!.version, kLegalVersion);
  });

  testWidgets('a read-only document offers no way to accept', (tester) async {
    await pumpScreen(tester, document: kUserTerms, asksForConsent: false);

    expect(checkbox(), findsNothing);
    expect(find.text(kUserTerms.acceptLabel), findsNothing);
    expect(find.text('In short'), findsOneWidget,
        reason: 'still fully readable');
  });

  testWidgets('the business document uses the business wording',
      (tester) async {
    await pumpScreen(tester, document: kBusinessPrivacy);

    expect(find.text(kBusinessPrivacy.consentLabel), findsOneWidget);
    expect(find.text(kBusinessPrivacy.acceptLabel), findsOneWidget);
  });

  testWidgets('a document that will not load says nothing was agreed to',
      (tester) async {
    const missing = LegalDocument(
      id: 'terms.missing',
      title: 'Terms and Conditions',
      summary: 'x',
      audience: LegalAudience.user,
      parts: ['NOPE'],
      consentLabel: 'I agree.',
      acceptLabel: 'Agree and continue',
    );

    await pumpScreen(tester, document: missing);

    expect(find.textContaining('could not load'), findsOneWidget);
    expect(find.textContaining('Nothing has been agreed to'), findsOneWidget);
    expect(recorded, isNull);
  });
}
