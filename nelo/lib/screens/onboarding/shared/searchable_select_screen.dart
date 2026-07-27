import 'package:nelo/screens/auth/shared/funnel_scaffold.dart';
import 'package:nelo/screens/headers/headers.dart';

/// One option in a [SearchableSelectScreen].
class SelectOption {
  final String id;
  final String name;

  const SelectOption({required this.id, required this.name});
}

/// Searchable single-choice list, following reference/state.png.
///
/// Search field, a scrolling list of bordered rows, and a pinned Continue
/// button that stays disabled until something is picked. Shared by the state
/// and LGA steps in both funnels — same screen, different data.
class SearchableSelectScreen extends StatefulWidget {
  final String title;
  final String subtitle;
  final String searchHint;

  /// Null while the list is still loading.
  final List<SelectOption>? options;

  final String emptyMessage;
  final Color accent;
  final int step;
  final int totalSteps;
  final VoidCallback onBack;
  final ValueChanged<SelectOption> onSubmit;

  /// Pre-selected id, so going back to this step keeps the choice.
  final String? initialSelectedId;

  const SearchableSelectScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.searchHint,
    required this.options,
    required this.accent,
    required this.step,
    required this.totalSteps,
    required this.onBack,
    required this.onSubmit,
    this.emptyMessage = 'Nothing matches that search.',
    this.initialSelectedId,
  });

  @override
  State<SearchableSelectScreen> createState() => _SearchableSelectScreenState();
}

class _SearchableSelectScreenState extends State<SearchableSelectScreen> {
  String _query = '';
  SelectOption? _selected;

  @override
  void initState() {
    super.initState();
    _restoreSelection();
  }

  @override
  void didUpdateWidget(SearchableSelectScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Options arrive asynchronously; re-apply the incoming selection once.
    if (oldWidget.options == null && widget.options != null) {
      _restoreSelection();
    }
  }

  void _restoreSelection() {
    final id = widget.initialSelectedId;
    final options = widget.options;
    if (id == null || options == null) return;

    for (final option in options) {
      if (option.id == id) {
        _selected = option;
        return;
      }
    }
  }

  List<SelectOption> get _filtered {
    final options = widget.options ?? const <SelectOption>[];
    if (_query.isEmpty) return options;

    final query = _query.toLowerCase();
    return options
        .where((option) => option.name.toLowerCase().contains(query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final isLoading = widget.options == null;
    final results = _filtered;

    return FunnelScaffold(
      step: widget.step,
      totalSteps: widget.totalSteps,
      onBack: widget.onBack,
      footer: CustomButton(
        text: 'Continue',
        color: widget.accent,
        textColor: kWhiteColor,
        onPressed:
            _selected == null ? null : () => widget.onSubmit(_selected!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text(
            widget.title,
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            widget.subtitle,
            style: textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 24),
          _SearchField(
            hint: widget.searchHint,
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 24),
          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (results.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: NotFoundWidget(
                title: 'No results',
                message: widget.emptyMessage,
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: results.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final option = results[index];
                return _OptionRow(
                  option: option,
                  accent: widget.accent,
                  isSelected: _selected?.id == option.id,
                  onTap: () => setState(() => _selected = option),
                );
              },
            ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;

  const _SearchField({required this.hint, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.4);

    return TextField(
      onChanged: onChanged,
      style: theme.textTheme.bodyLarge,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: theme.textTheme.bodyLarge?.copyWith(color: muted),
        prefixIcon: Icon(Icons.search, color: muted),
        filled: true,
        fillColor: theme.colorScheme.onSurface.withValues(alpha: 0.04),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  final SelectOption option;
  final Color accent;
  final bool isSelected;
  final VoidCallback onTap;

  const _OptionRow({
    required this.option,
    required this.accent,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial =
        option.name.isEmpty ? '?' : option.name.characters.first.toUpperCase();

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? accent.withValues(alpha: 0.06)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(kDefaultBorderRadius),
          border: Border.all(
            color: isSelected
                ? accent
                : theme.dividerColor.withValues(alpha: 0.5),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                initial,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                option.name,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle, color: accent, size: 22),
          ],
        ),
      ),
    );
  }
}
