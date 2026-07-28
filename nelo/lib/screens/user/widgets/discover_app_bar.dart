import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/widgets/shared_app_bar_actions.dart';
import 'package:nelo/screens/user/settings_screen/settings_screen.dart';
class DiscoverAppBar extends StatefulWidget implements PreferredSizeWidget {
  final bool isSearching;
  final TextEditingController searchController;
  final VoidCallback onSearchPressed;
  final VoidCallback onClearSearchPressed;
  final int requestCount;
  final VoidCallback? onBackToHome; // Added

  const DiscoverAppBar({
    super.key,
    required this.isSearching,
    required this.searchController,
    required this.onSearchPressed,
    required this.onClearSearchPressed,
    required this.requestCount,
    this.onBackToHome, // Added
  });

  @override
  State<DiscoverAppBar> createState() => _DiscoverAppBarState();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _DiscoverAppBarState extends State<DiscoverAppBar> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (widget.isSearching) {
      return AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios,
            color: theme.appBarTheme.foregroundColor,
            size: 16,
          ),
          onPressed: widget.onBackToHome ?? widget.onSearchPressed,
        ),
        title: TextField(
          controller: widget.searchController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Search Businesses...',
            border: InputBorder.none,
            hintStyle: theme.textTheme.bodyLarge?.copyWith(
              color: theme.appBarTheme.foregroundColor?.withValues(alpha: 0.5),
            ),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
          ),
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.appBarTheme.foregroundColor,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.close,
              size: 16,
              color: theme.appBarTheme.foregroundColor,
            ),
            onPressed: widget.onClearSearchPressed,
          ),
        ],
      );
    } else {
      return AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        titleSpacing: widget.onBackToHome != null ? 0 : kScreenPadding,
        // Matches CustomAppBar: the button keeps its 48 tap target, which
        // already sets the glyph on the content margin, and the inset nudges
        // it just inside. Squeezing the slot to 40 centred the chevron in 40
        // and put its ink outside the frame.
        leadingWidth: widget.onBackToHome != null ? 48 + kHeaderIconInset : null,
        leading: widget.onBackToHome != null
            ? Padding(
                padding: const EdgeInsets.only(left: kHeaderIconInset),
                child: IconButton(
                  icon: Icon(
                    Icons.arrow_back_ios,
                    color: theme.appBarTheme.foregroundColor,
                    size: 16,
                  ),
                  onPressed: widget.onBackToHome!,
                ),
              )
            : null,
        centerTitle: false,
        title: Text(
          'Discover',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.appBarTheme.foregroundColor,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            padding: const EdgeInsets.all(6),
            constraints: const BoxConstraints(),
            icon: Icon(
              Icons.search,
              color: theme.appBarTheme.foregroundColor,
              size: 16,
            ),
            onPressed: widget.onSearchPressed,
          ),
          SharedAppBarActions(
            onSettingsTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      );
    }
  }
}
