import 'package:nelo/models/legal_document.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/services/legal_handbook.dart';

/// Full-text legal screen with a consent footer.
///
/// One screen serves terms and privacy, customer and business — the wording,
/// the parts shown and the accent all come from the [LegalDocument]. Four
/// near-identical screens would drift, and legal text that drifts is the
/// thing that gets an app pulled.
///
/// Pass [onAccept] to ask for consent. Omit it and the screen is read-only,
/// which is what the settings entry points want: someone re-reading the
/// terms they already accepted should not be asked to accept them again.
class LegalDocumentScreen extends StatefulWidget {
  const LegalDocumentScreen({
    super.key,
    required this.document,
    this.onAccept,
    this.handbook,
  });

  final LegalDocument document;

  /// Called with the acceptance to record. Null means read-only.
  final void Function(LegalConsent consent)? onAccept;

  /// Injectable for tests, which have no asset bundle worth loading.
  final LegalHandbook? handbook;

  /// Convenience push. Returns the recorded consent, or null if the reader
  /// backed out without accepting.
  static Future<LegalConsent?> open(
    BuildContext context, {
    required LegalDocument document,
    bool requireConsent = false,
  }) {
    return Navigator.of(context).push<LegalConsent>(
      MaterialPageRoute(
        builder: (routeContext) => LegalDocumentScreen(
          document: document,
          onAccept: requireConsent
              ? (consent) => Navigator.of(routeContext).pop(consent)
              : null,
        ),
      ),
    );
  }

  @override
  State<LegalDocumentScreen> createState() => _LegalDocumentScreenState();
}

class _LegalDocumentScreenState extends State<LegalDocumentScreen> {
  final ScrollController _scroll = ScrollController();

  late final LegalHandbook _handbook = widget.handbook ?? LegalHandbook();
  late final Future<String> _markdown = _handbook.markdownFor(widget.document);

  List<LegalBlock>? _blocks;

  bool _agreed = false;

  /// Whether the reader has reached the end of the text.
  ///
  /// The checkbox stays disabled until they have. Consent to a document
  /// nobody could have read is not consent, and this is the cheapest honest
  /// way to make "I have read" mean something.
  bool _reachedEnd = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_reachedEnd || !_scroll.hasClients) return;

    // A small tolerance: overscroll physics and fractional pixels mean the
    // reader can sit visually at the bottom without hitting maxScrollExtent.
    final atEnd = _scroll.offset >= _scroll.position.maxScrollExtent - 24;
    if (atEnd) setState(() => _reachedEnd = true);
  }

  /// Text shorter than the viewport never scrolls, so nothing would ever mark
  /// it read. Checked after layout, once the extents are known.
  void _settleShortDocument() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _reachedEnd || !_scroll.hasClients) return;
      if (_scroll.position.maxScrollExtent <= 0) {
        setState(() => _reachedEnd = true);
      }
    });
  }

  Color get _accent => widget.document.audience == LegalAudience.business
      ? kBusinessAccent
      : kPrimaryColor;

  bool get _asksForConsent => widget.onAccept != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: CustomAppBar(
        title: widget.document.title,
        showBackButton: true,
        onBackButtonPressed: () => Navigator.of(context).pop(),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: FutureBuilder<String>(
                future: _markdown,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final markdown = snapshot.data ?? '';
                  if (snapshot.hasError || markdown.trim().isEmpty) {
                    return _unavailable(context);
                  }

                  _settleShortDocument();

                  // Parsed once and cached: rebuilds happen on every tick of
                  // the checkbox, and re-parsing thousands of lines for each
                  // would be absurd.
                  final blocks = _blocks ??= parseLegalMarkdown(markdown);

                  // Lazy: the summary is the first row and the version line
                  // the last, so scrolling to the end of the list is exactly
                  // the reader reaching the end of the document.
                  return Scrollbar(
                    controller: _scroll,
                    child: ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      itemCount: blocks.length + 2,
                      itemBuilder: (context, index) {
                        if (index == 0) return _summary(context);
                        if (index == blocks.length + 1) {
                          return _versionLine(context);
                        }
                        return LegalBlockView(
                          block: blocks[index - 1],
                          accent: _accent,
                        );
                      },
                    ),
                  );
                },
              ),
            ),
            if (_asksForConsent) _consentFooter(context),
          ],
        ),
      ),
    );
  }

  Widget _summary(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
        border: Border.all(color: _accent.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'In short',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: _accent,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.document.summary,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _versionLine(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Text(
        'Version $kLegalVersion',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
        ),
      ),
    );
  }

  Widget _unavailable(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.description_outlined,
              size: 40, color: theme.dividerColor),
          const SizedBox(height: 12),
          Text(
            'We could not load this document.',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            'Nothing has been agreed to. Please try again, or contact support '
            'if it keeps happening.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _consentFooter(BuildContext context) {
    final theme = Theme.of(context);
    final canAgree = _reachedEnd;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border(top: BorderSide(color: theme.dividerColor)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!canAgree)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.arrow_downward,
                      size: 14,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.5)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Scroll to the end to continue',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          InkWell(
            onTap: canAgree ? () => setState(() => _agreed = !_agreed) : null,
            borderRadius: BorderRadius.circular(kDefaultBorderRadius),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _agreed,
                    activeColor: _accent,
                    onChanged: canAgree
                        ? (value) => setState(() => _agreed = value ?? false)
                        : null,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        widget.document.consentLabel,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: canAgree
                              ? null
                              : theme.colorScheme.onSurface
                                  .withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: CustomButton(
              text: widget.document.acceptLabel,
              color: _accent,
              textColor: kWhiteColor,
              onPressed: _agreed && canAgree ? _accept : null,
            ),
          ),
        ],
      ),
    );
  }

  void _accept() {
    widget.onAccept?.call(LegalConsent(
      documentId: widget.document.id,
      version: kLegalVersion,
      acceptedAt: DateTime.now(),
    ));
  }
}
