import 'package:nelo/screens/headers/headers.dart';

class SelectionItem {
  final String label;
  final dynamic value;
  final IconData? icon;

  const SelectionItem({
    required this.label,
    required this.value,
    this.icon,
  });
}

class SelectionBottomSheet extends StatefulWidget {
  final String title;
  final List<SelectionItem> items;
  final dynamic initialSelection;
  final ValueChanged<dynamic> onApply;
  final bool showSearch;
  final String? searchHint;

  const SelectionBottomSheet({
    super.key,
    required this.title,
    required this.items,
    required this.onApply,
    this.initialSelection,
    this.showSearch = false,
    this.searchHint,
  });

  @override
  State<SelectionBottomSheet> createState() => _SelectionBottomSheetState();
}

class _SelectionBottomSheetState extends State<SelectionBottomSheet> {
  dynamic _selectedItemValue;
  List<SelectionItem> _filteredItems = [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedItemValue = widget.initialSelection;
    _filteredItems = List.from(widget.items);
  }

  void _onSearchChanged(String query) {
    setState(() {
      _filteredItems = widget.items
          .where((item) =>
              item.label.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  void _onItemSelected(dynamic value) {
    setState(() {
      _selectedItemValue = value;
    });
  }

  void _onReset() {
    setState(() {
      _selectedItemValue = null;
      _searchController.clear();
      _filteredItems = List.from(widget.items);
    });
  }

  void _onApply() {
    widget.onApply(_selectedItemValue);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Container(
      padding: const EdgeInsets.all(24.0),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: textTheme.headlineSmall,
          ),
          if (widget.showSearch) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: widget.searchHint ?? 'Search...',
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Flexible(
            child: _filteredItems.isEmpty
                ? const Center(child: Text('No results found.'))
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: _filteredItems.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = _filteredItems[index];
                      final isSelected = _selectedItemValue == item.value;
                      return InkWell(
                        onTap: () => _onItemSelected(item.value),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 16.0, horizontal: 8.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: textTheme.bodyLarge?.copyWith(
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isSelected
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                Icon(Icons.check_circle,
                                    color: theme.colorScheme.primary),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: CustomButton.faded(
                  text: 'Reset',
                  onPressed: _onReset,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: CustomButton.primary(
                  text: 'Apply',
                  onPressed: _onApply,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
