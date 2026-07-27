import 'package:flutter/services.dart';
import 'package:nelo/config/legal_documents.dart';
import 'package:nelo/models/legal_document.dart';

/// Reads the legal handbook and slices it into the parts a document needs.
///
/// The handbook is one 5,000-line markdown file split by `# PART <numeral>`
/// markers. Slicing at load time keeps a single source of truth: editing the
/// handbook changes what every screen shows, with nothing to regenerate and
/// no second copy to forget.
class LegalHandbook {
  LegalHandbook({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  /// Parsed once per instance. The file is large and never changes at
  /// runtime, so re-reading it per screen is pure waste.
  Map<String, String>? _parts;

  static final RegExp _partHeading = RegExp(r'^#\s+PART\s+([IVXLC]+)\s*$');

  /// Every part in the handbook, keyed by numeral.
  Future<Map<String, String>> parts() async {
    final cached = _parts;
    if (cached != null) return cached;

    final raw = await _bundle.loadString(kLegalHandbookAsset);
    return _parts = parseParts(raw);
  }

  /// The markdown for [document], parts joined in the order it declares.
  ///
  /// A part the handbook does not contain is skipped rather than thrown on:
  /// a mis-numbered part in one document must not leave someone unable to
  /// read the terms they are being asked to accept.
  Future<String> markdownFor(LegalDocument document) async {
    final available = await parts();

    return document.parts
        .map((numeral) => available[numeral])
        .whereType<String>()
        .join('\n\n');
  }

  /// Which of [document]'s parts are missing from the handbook. Empty when
  /// the document is intact — see the test that asserts exactly that.
  Future<List<String>> missingParts(LegalDocument document) async {
    final available = await parts();
    return document.parts
        .where((numeral) => !available.containsKey(numeral))
        .toList();
  }

  /// Splits raw handbook markdown on its `# PART` headings.
  ///
  /// The heading line itself is dropped — "PART XIV" means nothing to a
  /// reader outside the handbook, and the title line beneath it carries the
  /// actual name of the policy.
  static Map<String, String> parseParts(String raw) {
    final parts = <String, String>{};

    String? current;
    var buffer = <String>[];

    void flush() {
      final numeral = current;
      if (numeral != null) {
        parts[numeral] = buffer.join('\n').trim();
      }
    }

    for (final line in raw.split('\n')) {
      final match = _partHeading.firstMatch(line.trim());
      if (match != null) {
        flush();
        current = match.group(1);
        buffer = [];
        continue;
      }
      if (current != null) buffer.add(line);
    }
    flush();

    return parts;
  }
}
