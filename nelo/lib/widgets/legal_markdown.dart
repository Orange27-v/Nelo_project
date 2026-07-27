import 'package:nelo/screens/headers/headers.dart';

/// One renderable piece of a legal document.
///
/// The handbook is parsed into blocks first so the screen can lay them out
/// lazily. A terms document runs to thousands of lines; building all of it
/// eagerly into a Column costs a visible stall on the low-end Android this
/// app is aimed at.
sealed class LegalBlock {
  const LegalBlock();
}

class LegalHeading extends LegalBlock {
  const LegalHeading(this.level, this.text);

  /// 1 is a policy title, 2 a numbered clause, 3 a sub-clause.
  final int level;
  final String text;
}

class LegalParagraph extends LegalBlock {
  const LegalParagraph(this.text);
  final String text;
}

class LegalBullet extends LegalBlock {
  const LegalBullet(this.text);
  final String text;
}

class LegalNumbered extends LegalBlock {
  const LegalNumbered(this.number, this.text);
  final String number;
  final String text;
}

/// Parses the subset of markdown the handbook actually uses: `#`/`##`/`###`
/// headings, paragraphs, `-` bullets, `1.` items, `**bold**` spans, `|` rows
/// and `---` rules.
///
/// A parser rather than a package: the handbook is written by us in a narrow
/// style, so a full CommonMark dependency would be weight for features
/// nothing in the document uses.
List<LegalBlock> parseLegalMarkdown(String markdown) {
  final blocks = <LegalBlock>[];
  final paragraph = <String>[];

  void flush() {
    if (paragraph.isEmpty) return;
    blocks.add(LegalParagraph(paragraph.join(' ')));
    paragraph.clear();
  }

  for (final raw in markdown.split('\n')) {
    final trimmed = raw.trim();

    if (trimmed.isEmpty) {
      flush();
      continue;
    }

    // Rules separate parts, but the heading beneath is already a strong
    // enough break — a line as well would only add noise.
    if (trimmed == '---' || trimmed == '***') {
      flush();
      continue;
    }

    if (trimmed.startsWith('#')) {
      flush();
      final space = trimmed.indexOf(' ');
      final level = space == -1 ? trimmed.length : space;
      final text = trimmed.substring(level).trim();
      if (text.isNotEmpty) blocks.add(LegalHeading(level, text));
      continue;
    }

    if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
      flush();
      blocks.add(LegalBullet(trimmed.substring(2).trim()));
      continue;
    }

    final numbered = RegExp(r'^(\d+)\.\s+(.*)').firstMatch(trimmed);
    if (numbered != null) {
      flush();
      blocks.add(LegalNumbered(numbered.group(1)!, numbered.group(2)!));
      continue;
    }

    // Table rows are flattened rather than laid out. The handbook uses them
    // for short key/value pairs, and a real table would scroll sideways on a
    // phone — worse to read than a plain line.
    if (trimmed.startsWith('|')) {
      flush();
      final cells = trimmed
          .split('|')
          .map((cell) => cell.trim())
          .where((cell) => cell.isNotEmpty)
          .toList();
      final isDivider =
          cells.every((cell) => RegExp(r'^:?-{2,}:?$').hasMatch(cell));
      if (isDivider || cells.isEmpty) continue;

      blocks.add(LegalParagraph(cells.join('  —  ')));
      continue;
    }

    paragraph.add(trimmed);
  }

  flush();
  return blocks;
}

/// Renders a single parsed block.
class LegalBlockView extends StatelessWidget {
  const LegalBlockView({
    super.key,
    required this.block,
    this.accent = kPrimaryColor,
  });

  final LegalBlock block;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final body = textTheme.bodyMedium?.copyWith(
      height: 1.55,
      color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
    );

    return switch (block) {
      LegalHeading(:final level, :final text) => _heading(context, level, text),
      LegalParagraph(:final text) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _RichLine(text: text, style: body),
        ),
      LegalBullet(:final text) => Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8, right: 10),
                child: Container(
                  width: 5,
                  height: 5,
                  decoration:
                      BoxDecoration(color: accent, shape: BoxShape.circle),
                ),
              ),
              Expanded(child: _RichLine(text: text, style: body)),
            ],
          ),
        ),
      LegalNumbered(:final number, :final text) => Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 24,
                child: Text(
                  '$number.',
                  style:
                      body?.copyWith(color: accent, fontWeight: FontWeight.bold),
                ),
              ),
              Expanded(child: _RichLine(text: text, style: body)),
            ],
          ),
        ),
    };
  }

  Widget _heading(BuildContext context, int level, String text) {
    final textTheme = Theme.of(context).textTheme;

    final style = switch (level) {
      1 => textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
      2 => textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      _ => textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    };

    return Padding(
      padding: EdgeInsets.only(top: level == 1 ? 28 : 20, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: style),
          if (level == 1) ...[
            const SizedBox(height: 8),
            Container(width: 40, height: 3, color: accent),
          ],
        ],
      ),
    );
  }
}

/// Renders a whole document eagerly. Fine for short excerpts; the legal
/// screen builds blocks lazily instead.
class LegalMarkdown extends StatelessWidget {
  const LegalMarkdown({
    super.key,
    required this.markdown,
    this.accent = kPrimaryColor,
  });

  final String markdown;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final block in parseLegalMarkdown(markdown))
          LegalBlockView(block: block, accent: accent),
      ],
    );
  }
}

/// A line of text with `**bold**` spans resolved.
class _RichLine extends StatelessWidget {
  const _RichLine({required this.text, this.style});

  final String text;
  final TextStyle? style;

  static final RegExp _bold = RegExp(r'\*\*(.+?)\*\*');

  @override
  Widget build(BuildContext context) {
    final spans = <TextSpan>[];
    var index = 0;

    for (final match in _bold.allMatches(text)) {
      if (match.start > index) {
        spans.add(TextSpan(text: text.substring(index, match.start)));
      }
      spans.add(TextSpan(
        text: match.group(1),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ));
      index = match.end;
    }
    if (index < text.length) {
      spans.add(TextSpan(text: text.substring(index)));
    }

    return RichText(text: TextSpan(style: style, children: spans));
  }
}
