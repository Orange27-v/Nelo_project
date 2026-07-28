import 'package:nelo/models/interest_option.dart';
import 'package:nelo/screens/headers/headers.dart';

/// Searchable interest grid, shared by both funnels.
///
/// The widget owns search and selection only. Headline, accent colour and
/// the continue action stay with the caller, because the customer picks
/// "what I want to see" and the business picks "who I want to reach" —
/// same control, different meaning.
///
/// The catalogue is passed in rather than compiled in. Selection is by
/// **slug**: the display name is not the key, two categories can read alike,
/// and the write endpoints take slugs. The app used to ship its own list and
/// it had drifted from the server's by a duplicate entry.
class InterestSelectionView extends StatefulWidget {
  /// The catalogue, fetched from `GET /interests` by the caller.
  final List<InterestOption> options;

  /// Selected slugs.
  final List<String> initialSelection;
  final ValueChanged<List<String>> onSelectionChanged;

  /// Colour for selected chips. Lets the business flow stay teal.
  final Color accent;

  const InterestSelectionView({
    super.key,
    required this.options,
    required this.onSelectionChanged,
    this.initialSelection = const [],
    required this.accent,
  });

  @override
  State<InterestSelectionView> createState() => _InterestSelectionViewState();
}

class _InterestSelectionViewState extends State<InterestSelectionView> {
  late List<String> _selected;
  late List<InterestOption> _filtered;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selected = List.from(widget.initialSelection);
    _filtered = widget.options;
  }

  @override
  void didUpdateWidget(covariant InterestSelectionView oldWidget) {
    super.didUpdateWidget(oldWidget);

    // The catalogue arrives asynchronously, so it can land after the first
    // build. Re-apply whatever is typed rather than dropping back to the
    // full list underneath the customer.
    if (oldWidget.options != widget.options) _applyQuery(_query);
  }

  void _applyQuery(String query) {
    final needle = query.toLowerCase();

    setState(() {
      _query = query;
      _filtered = needle.isEmpty
          ? widget.options
          : widget.options
              .where((option) =>
                  option.name.toLowerCase().contains(needle) ||
                  (option.group?.toLowerCase().contains(needle) ?? false))
              .toList(growable: false);
    });
  }

  void _toggle(String slug) {
    setState(() {
      if (_selected.contains(slug)) {
        _selected.remove(slug);
      } else {
        _selected.add(slug);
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
          onChanged: _applyQuery,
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
              final isSelected = _selected.contains(interest.slug);

              return GestureDetector(
                onTap: () => _toggle(interest.slug),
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
                        _iconFor(interest),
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

  /// An icon for a category the server described in words.
  ///
  /// Derived from the group rather than shipped as a parallel table keyed by
  /// name — that table is exactly what drifted last time. A category in a
  /// group this build has never seen still renders, just generically.
  IconData _iconFor(InterestOption option) => switch (option.group) {
        'Retail & E-commerce' => Icons.storefront_outlined,
        'Services' => Icons.handyman_outlined,
        'Food & Beverage' => Icons.restaurant_outlined,
        'Digital Goods' => Icons.devices_outlined,
        'B2B' => Icons.business_center_outlined,
        'Creative & Artistic' => Icons.palette_outlined,
        'Active & Outdoors' => Icons.directions_run_outlined,
        'Intellectual & Learning' => Icons.school_outlined,
        'Relaxation & Social' => Icons.spa_outlined,
        'Rental & Sharing' => Icons.key_outlined,
        'Nigerian Specialties' => Icons.local_mall_outlined,
        'Community & Religion' => Icons.groups_outlined,
        'Tech & High-Skill' => Icons.code_outlined,
        'Logistics & Transporation' => Icons.local_shipping_outlined,
        'Subscriptions & Bills' => Icons.receipt_long_outlined,
        _ => Icons.category_outlined,
      };
}
