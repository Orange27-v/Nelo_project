import 'package:nelo/screens/headers/headers.dart';

/// Reason picker shown when flagging a sync. Shared by both Syncs screens.
class FlagReasonSheet extends StatefulWidget {
  /// Who is being flagged — used in the explanatory line.
  final String subjectName;

  /// Called with the chosen reason after the sheet closes.
  final ValueChanged<String> onSubmit;

  const FlagReasonSheet({
    super.key,
    required this.subjectName,
    required this.onSubmit,
  });

  static const List<String> reasons = [
    'Inappropriate Behavior',
    'Fraudulent Activity',
    'Spam',
    'Inaccurate Information',
    'Other',
  ];

  /// Convenience opener.
  static void show({
    required BuildContext context,
    required String subjectName,
    required ValueChanged<String> onSubmit,
  }) {
    AppBottomSheet.show(
      context: context,
      child: FlagReasonSheet(subjectName: subjectName, onSubmit: onSubmit),
    );
  }

  @override
  State<FlagReasonSheet> createState() => _FlagReasonSheetState();
}

class _FlagReasonSheetState extends State<FlagReasonSheet> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.onSurface.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Flag Sync',
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Please select a reason for flagging this sync with '
            '${widget.subjectName}.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 24),
          ...FlagReasonSheet.reasons.map((reason) {
            final isSelected = _selected == reason;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: () => setState(() => _selected = reason),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? kPrimaryColor.withValues(alpha: 0.05)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected
                          ? kPrimaryColor
                          : theme.dividerColor.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        reason,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isSelected
                              ? kPrimaryColor
                              : colorScheme.onSurface,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      const Spacer(),
                      if (isSelected)
                        const Icon(Icons.check_circle,
                            color: kPrimaryColor, size: 20),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _selected == null
                  ? null
                  : () {
                      final reason = _selected!;
                      Navigator.pop(context);
                      widget.onSubmit(reason);
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: const StadiumBorder(),
                disabledBackgroundColor: kPrimaryColor.withValues(alpha: 0.3),
              ),
              child: const Text('Continue',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
