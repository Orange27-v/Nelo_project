import 'package:nelo/models/legal_document.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/legal/legal_document_screen.dart';

/// Links to the full legal documents for one side of the marketplace.
///
/// Sits under a consent checkbox. The short summary above a checkbox is the
/// honest gist; this is the route to the text it summarises, and without it
/// the tick is agreement to something the person had no way to read.
class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key, required this.audience});

  final LegalAudience audience;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final documents = legalDocumentsFor(audience);
    final accent =
        audience == LegalAudience.business ? kBusinessAccent : kPrimaryColor;

    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: Wrap(
        spacing: 20,
        runSpacing: 4,
        children: [
          for (final document in documents)
            GestureDetector(
              onTap: () =>
                  LegalDocumentScreen.open(context, document: document),
              child: Text(
                'Read the ${document.title}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                  decorationColor: accent,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
