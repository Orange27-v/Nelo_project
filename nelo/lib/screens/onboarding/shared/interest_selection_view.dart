import 'package:nelo/screens/headers/headers.dart';

/// Searchable interest grid, shared by both funnels.
///
/// The widget owns search and selection only. Headline, accent colour and
/// the continue action stay with the caller, because the customer picks
/// "what I want to see" and the business picks "who I want to reach" —
/// same control, different meaning.
class InterestSelectionView extends StatefulWidget {
  final List<String> initialSelection;
  final ValueChanged<List<String>> onSelectionChanged;

  /// Colour for selected chips. Lets the business flow stay teal.
  final Color accent;

  const InterestSelectionView({
    super.key,
    required this.onSelectionChanged,
    this.initialSelection = const [],
    required this.accent,
  });

  @override
  State<InterestSelectionView> createState() => _InterestSelectionViewState();
}

class _InterestSelectionViewState extends State<InterestSelectionView> {
  late List<String> _selected;
  List<Interest> _filtered = List.from(interests);

  @override
  void initState() {
    super.initState();
    _selected = List.from(widget.initialSelection);
  }

  void _onSearchChanged(String query) {
    setState(() {
      _filtered = interests
          .where((i) => i.name.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  void _toggle(String name) {
    setState(() {
      if (_selected.contains(name)) {
        _selected.remove(name);
      } else {
        _selected.add(name);
      }
    });
    widget.onSelectionChanged(List.unmodifiable(_selected));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomTextField.search(
          onChanged: _onSearchChanged,
          hintText: 'Search categories',
        ),
        const SizedBox(height: 20),
        if (_filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: NotFoundWidget(
              title: 'No categories found',
              message: 'Try a different word.',
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.1,
            ),
            itemCount: _filtered.length,
            itemBuilder: (context, index) {
              final interest = _filtered[index];
              final isSelected = _selected.contains(interest.name);

              return GestureDetector(
                onTap: () => _toggle(interest.name),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? widget.accent.withValues(alpha: 0.1)
                        : theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(kDefaultBorderRadius),
                    border: Border.all(
                      color: isSelected ? widget.accent : theme.dividerColor,
                      width: 1.5,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6.0, vertical: 10.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        interest.icon,
                        color: isSelected
                            ? widget.accent
                            : theme.colorScheme.onSurface
                                .withValues(alpha: 0.4),
                        size: 22,
                      ),
                      const SizedBox(height: 6),
                      Flexible(
                        child: Text(
                          interest.name,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: isSelected
                                ? widget.accent
                                : theme.colorScheme.onSurface,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
