import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/widgets/shared_app_bar_actions.dart';
import 'package:nelo/screens/user/settings_screen/settings_screen.dart';

class CustomAppBar extends StatefulWidget implements PreferredSizeWidget {
  final String title;
  final bool showBackButton;
  final bool showSearchButton;
  final VoidCallback? onSearchPressed;
  final bool isSearching;
  final TextEditingController? searchController;
  final VoidCallback? onClearSearchPressed;
  final List<Widget>? actions; // New parameter
  final VoidCallback? onBackButtonPressed; // New parameter
  final bool showDefaultActions; // New parameter

  const CustomAppBar({
    super.key,
    required this.title,
    this.showBackButton = false,
    this.showSearchButton = false,
    this.onSearchPressed,
    this.isSearching = false,
    this.searchController,
    this.onClearSearchPressed,
    this.actions, // Initialize new parameter
    this.onBackButtonPressed, // Initialize new parameter
    this.showDefaultActions = false, // Initialize new parameter
  });

  @override
  State<CustomAppBar> createState() => _CustomAppBarState();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _CustomAppBarState extends State<CustomAppBar> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appBarTheme = theme.appBarTheme;

    if (widget.isSearching) {
      return AppBar(
        backgroundColor: appBarTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: appBarTheme.foregroundColor),
          onPressed: widget.onSearchPressed,
        ),
        title: TextField(
          controller: widget.searchController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search...',
            border: InputBorder.none,
          ),
          style: theme.textTheme.titleLarge?.copyWith(
            color: appBarTheme.foregroundColor,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.close, color: appBarTheme.foregroundColor),
            onPressed: widget.onClearSearchPressed,
          ),
        ],
      );
    } else {
      return AppBar(
        backgroundColor: appBarTheme.backgroundColor,
        elevation: 0,
        titleSpacing: widget.showBackButton ? 0 : kScreenPadding,
        // 48 is the button's own tap target, which already sets the 16pt
        // glyph on the content margin; the extra inset nudges it just inside.
        // Squeezing the slot to 40, as this used to, centred the chevron
        // inside 40 and put its ink 12 from the edge — outside the frame.
        leadingWidth: widget.showBackButton ? 48 + kHeaderIconInset : null,
        leading: widget.showBackButton
            ? Padding(
                padding: const EdgeInsets.only(left: kHeaderIconInset),
                child: IconButton(
                  icon: Icon(
                    Icons.arrow_back_ios,
                    size: 16,
                    color: appBarTheme.foregroundColor,
                  ),
                  onPressed: widget.onBackButtonPressed ??
                      () => Navigator.of(context).maybePop(),
                ),
              )
            : null,
        title: Text(
          widget.title,
          style: theme.textTheme.titleLarge?.copyWith(
            color: appBarTheme.foregroundColor,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
        actions: [
          if (widget.showSearchButton)
            IconButton(
              padding: const EdgeInsets.all(6),
              constraints: const BoxConstraints(),
              icon: Icon(
                Icons.search,
                size: 16,
                color: appBarTheme.foregroundColor,
              ),
              onPressed: widget.onSearchPressed,
            ),
          ...(widget.actions ?? []),
          if (widget.showDefaultActions) SharedAppBarActions(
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
