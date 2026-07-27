import 'package:nelo/screens/headers/headers.dart';

class SortFilterBar extends StatefulWidget {
  final ValueChanged<SortOption?>? onSortApplied;
  final ValueChanged<String?>? onFilterApplied;

  const SortFilterBar({
    super.key,
    this.onSortApplied,
    this.onFilterApplied,
  });

  @override
  State<SortFilterBar> createState() => _SortFilterBarState();
}

class _SortFilterBarState extends State<SortFilterBar> {
  SortOption? _selectedSortOption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      padding: const EdgeInsets.symmetric(vertical: 5.0),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.09),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Expanded(
            child: InkWell(
              onTap: () {
                AppBottomSheet.show(
                  context: context,
                  child: SelectionBottomSheet(
                    title: 'Sort by',
                    items: sortOptions
                        .map((e) => SelectionItem(label: e.label, value: e))
                        .toList(),
                    initialSelection: _selectedSortOption,
                    onApply: (selectedOption) {
                      setState(() {
                        _selectedSortOption = selectedOption;
                      });
                      widget.onSortApplied?.call(selectedOption);
                    },
                  ),
                );
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.sort,
                        color: colorScheme.onSurface.withValues(alpha: 0.7)),
                    const SizedBox(width: 8),
                    Text(
                      'Sort',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          VerticalDivider(
            width: 1,
            thickness: 1,
            indent: 8,
            endIndent: 8,
            color: theme.dividerColor,
          ),
          Expanded(
            child: InkWell(
              onTap: () {
                AppBottomSheet.show(
                  context: context,
                  child: SelectionBottomSheet(
                    title: 'Filter by',
                    items: const [
                      SelectionItem(label: 'Not Started', value: 'Not Started'),
                      SelectionItem(label: 'In Progress', value: 'In Progress'),
                      SelectionItem(label: 'Completed', value: 'Completed'),
                    ],
                    onApply: (selectedOption) {
                      widget.onFilterApplied?.call(selectedOption);
                    },
                  ),
                );
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.filter_list,
                        color: colorScheme.onSurface.withValues(alpha: 0.7)),
                    const SizedBox(width: 8),
                    Text(
                      'Filter',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
