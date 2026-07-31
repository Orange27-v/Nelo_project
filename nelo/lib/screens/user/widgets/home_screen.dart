import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/home/home_bloc.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/widgets/action_buttons.dart';
import 'package:nelo/screens/user/widgets/activity_feed.dart';
import 'package:nelo/screens/user/widgets/app_bar.dart';
import 'package:nelo/screens/user/widgets/discover_businesses.dart';
import 'package:nelo/screens/user/widgets/info_section.dart';
import 'package:nelo/widgets/balance_card.dart';

/// The customer dashboard.
///
/// One call fills the whole screen — balance, pending, the activity feed and
/// the badge counts — and Discover and the story rail come alongside it. That
/// is deliberate: four sequential round trips on a Nigerian mobile network is
/// several seconds of blank screen before a balance appears.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    context.read<HomeBloc>().add(const HomeRequested());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Rewards mature against the wall clock, and the server sweeps them on a
  /// schedule. Refreshing on resume is what stops somebody opening the app to
  /// a pending figure that cleared while their phone was in a pocket.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<HomeBloc>().add(const HomeRequested(silent: true));
    }
  }

  Future<void> _refresh() async {
    context.read<HomeBloc>().add(const HomeRequested(silent: true));

    await context
        .read<HomeBloc>()
        .stream
        .firstWhere((state) => state.status != HomeStatus.loading);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0.0,
        titleSpacing: 0,
        title: const DashboardAppBar(),
      ),
      body: SafeArea(
        child: BlocConsumer<HomeBloc, HomeState>(
          // A first load with nothing to show gets the full-page message
          // below. A failed *refresh* keeps the old figures on screen, so
          // without this the only sign anything went wrong was that nothing
          // changed.
          listenWhen: (previous, current) =>
              current.errorMessage != null &&
              previous.errorMessage != current.errorMessage &&
              current.home != null,
          listener: (context, state) => AppToast.show(
            context,
            message: state.errorMessage!,
            type: ToastType.error,
          ),
          builder: (context, state) {
            final home = state.home;

            if (home == null) {
              return state.hasError
                  ? _CouldNotLoad(
                      message: state.errorMessage ??
                          'Check your connection and try again.',
                      onRetry: () =>
                          context.read<HomeBloc>().add(const HomeRequested()),
                    )
                  : const Center(child: CircularProgressIndicator());
            }

            return RefreshIndicator(
              onRefresh: _refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: kScreenPadding,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Above the balance, because it is the one thing on this
                    // screen that is about the app rather than the money.
                    // Renders nothing, spacing included, when there is nothing
                    // to say.
                    const UpdateNudge(),
                    BalanceCard(
                      available: home.available,
                      pending: home.pending,
                    ),
                    const SizedBox(height: 10),
                    const ActionButtons(),
                    const SizedBox(height: 10),
                    // Both of these render nothing when they have nothing, so
                    // the spacing goes with them — otherwise a new customer
                    // with no businesses in their categories and no promotion
                    // running gets 20 points of empty air instead.
                    if (state.discover.isNotEmpty) ...[
                      DiscoverBusinesses(businesses: state.discover),
                      const SizedBox(height: 10),
                    ],
                    if (state.banners.isNotEmpty) ...[
                      InfoSection(
                        banners: state.banners,
                        dismissible: false,
                      ),
                      const SizedBox(height: 10),
                    ],
                    ActivityFeed(entries: home.activity),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Nothing loaded at all — a first open with no connection. Distinct from a
/// failed refresh, which keeps whatever was already on screen.
class _CouldNotLoad extends StatelessWidget {
  const _CouldNotLoad({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 20),
            CustomButton.primary(text: 'Try again', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
