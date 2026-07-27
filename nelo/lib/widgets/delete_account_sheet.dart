import 'package:nelo/screens/headers/headers.dart';

/// Consent step for permanent account deletion.
///
/// Deliberately heavier than the sign-out confirmation: deletion is
/// irreversible and forfeits money, so the sheet spells out each consequence
/// and the destructive action stays disabled until the person has explicitly
/// ticked that they understand. Shared by both roles — the caller supplies
/// the consequences that apply to it.
class DeleteAccountSheet extends StatefulWidget {
  /// What this person specifically loses. Shown as a checklist.
  final List<String> consequences;

  /// The sentence they must agree to before the button enables.
  final String consentLabel;

  /// Runs only after consent is given and the sheet has closed.
  final VoidCallback onConfirm;

  const DeleteAccountSheet({
    super.key,
    required this.consequences,
    required this.consentLabel,
    required this.onConfirm,
  });

  static void show({
    required BuildContext context,
    required List<String> consequences,
    required String consentLabel,
    required VoidCallback onConfirm,
  }) {
    AppBottomSheet.show(
      context: context,
      child: DeleteAccountSheet(
        consequences: consequences,
        consentLabel: consentLabel,
        onConfirm: onConfirm,
      ),
    );
  }

  @override
  State<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<DeleteAccountSheet> {
  bool _consented = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.delete_outline,
                  color: Colors.red, size: 28),
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              'Delete your account',
              style: textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'This is permanent. We cannot restore your account or anything '
              'in it once it is gone.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
          const SizedBox(height: 22),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(kDefaultBorderRadius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < widget.consequences.length; i++) ...[
                  if (i != 0) const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(Icons.remove_circle_outline,
                            size: 15, color: Colors.red),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.consequences[i],
                          style: textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.75),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

          // The consent gate. Nothing is deleted until this is ticked.
          InkWell(
            onTap: () => setState(() => _consented = !_consented),
            borderRadius: BorderRadius.circular(kDefaultBorderRadius),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _consented,
                    activeColor: Colors.red,
                    onChanged: (v) => setState(() => _consented = v ?? false),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        widget.consentLabel,
                        style: textTheme.bodyMedium,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          CustomButton(
            text: 'Delete my account',
            color: Colors.red,
            textColor: kWhiteColor,
            onPressed: _consented
                ? () {
                    Navigator.of(context).pop();
                    widget.onConfirm();
                  }
                : null,
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Keep my account',
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
