import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/business/business_home_bloc.dart';
import 'package:nelo/logic/blocs/navigation/navigation_bloc.dart';
import 'package:nelo/logic/blocs/navigation/navigation_event.dart';
import 'package:nelo/models/lead.dart';
import 'package:nelo/screens/business/widgets/business_action_grid.dart';
import 'package:nelo/screens/business/widgets/business_app_bar.dart';
import 'package:nelo/screens/business/widgets/business_summary_card.dart';
import 'package:nelo/screens/headers/headers.dart';

/// The merchant dashboard.
///
/// One call fills the whole screen. The figures are the ones a merchant
/// decides with — how many customers they have reached, how often an ask is
/// accepted, and how many more syncs the balance buys — and every one of them
/// is computed on the server rather than assembled here.
class BusinessHomeScreen extends StatefulWidget {
  const BusinessHomeScreen({super.key});

  @override
  State<BusinessHomeScreen> createState() => _BusinessHomeScreenState();
}

/// Where everything below the full-bleed header sits.
const _contentMargin = EdgeInsets.symmetric(horizontal: kScreenPadding);

class _BusinessHomeScreenState extends State<BusinessHomeScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    context.read<BusinessHomeBloc>().add(const BusinessHomeRequested());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// A top-up lands by webhook while the app is in the background, and a
  /// customer can accept at any moment. Both move figures on this screen.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context
          .read<BusinessHomeBloc>()
          .add(const BusinessHomeRequested(silent: true));
    }
  }

  Future<void> _refresh() async {
    context
        .read<BusinessHomeBloc>()
        .add(const BusinessHomeRequested(silent: true));

    await context
        .read<BusinessHomeBloc>()
        .stream
        .firstWhere((state) => !state.isLoading);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: BlocConsumer<BusinessHomeBloc, BusinessHomeState>(
          // Same reasoning as the customer dashboard: a failed refresh keeps
          // the last figures, so the failure needs saying out loud.
          listenWhen: (previous, current) =>
              current.message != null &&
              previous.message != current.message &&
              current.hasLoaded,
          listener: (context, state) => AppToast.show(
            context,
            message: state.message!,
            type: ToastType.error,
          ),
          builder: (context, state) {
            if (state.status == BusinessHomeStatus.failed) {
              return _CouldNotLoad(
                message:
                    state.message ?? 'Check your connection and try again.',
                onRetry: () => context
                    .read<BusinessHomeBloc>()
                    .add(const BusinessHomeRequested()),
              );
            }

            if (!state.hasLoaded) {
              return const Center(child: CircularProgressIndicator());
            }

            return RefreshIndicator(
              onRefresh: _refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                // No padding of its own on the two sides the header touches:
                // it has to reach the screen edge, and start at the top of the
                // safe area, for its icons to land where the AppBar icons do
                // on every other screen.
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const BusinessAppBar(),
                    const SizedBox(height: 12),

                    // Same card as the customer dashboard: it is one binary,
                    // so a merchant is exactly as out of date as a customer on
                    // the same phone.
                    const UpdateNudge(padding: EdgeInsets.only(bottom: 8)),

                    const SizedBox(height: 20),
                    Padding(
                      padding: _contentMargin,
                      child: BusinessSummaryCard(
                        home: state.home,
                        wallet: state.wallet,
                      ),
                    ),
                    const SizedBox(height: 32),
                    const Padding(
                      padding: _contentMargin,
                      child: ContentCard(
                        title: 'Merchant actions',
                        child: BusinessActionGrid(),
                      ),
                    ),
                    const SizedBox(height: 32),
                    if (state.home.requestsAwaitingYou > 0) ...[
                      Padding(
                        padding: _contentMargin,
                        child: _AwaitingYou(
                          count: state.home.requestsAwaitingYou,
                          onOpen: () => context
                              .read<NavigationBloc>()
                              .add(const BusinessTabChanged(2)),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                    Padding(
                      padding: _contentMargin,
                      child: _RecentSyncs(recent: state.home.recent),
                    ),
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

/// Customers who asked first.
///
/// Worth a prompt of its own: somebody reaching out to a business is the
/// cheapest lead there is, and it expires after fourteen days.
class _AwaitingYou extends StatelessWidget {
  const _AwaitingYou({required this.count, required this.onOpen});

  final int count;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: kBusinessAccent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(kDefaultBorderRadius),
          border: Border.all(color: kBusinessAccent.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.mark_email_unread_outlined,
                color: kBusinessAccent, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '$count customer${count == 1 ? '' : 's'} asked to sync with '
                'you.',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 12),
          ],
        ),
      ),
    );
  }
}

/// Who just synced.
///
/// Names and cities only. The number was disclosed once, at acceptance, and
/// the merchant already wrote it to their device — repeating it on a dashboard
/// would be a second disclosure with no second consent behind it.
class _RecentSyncs extends StatelessWidget {
  const _RecentSyncs({required this.recent});

  final List<RecentSync> recent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Recently synced', style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        if (recent.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24.0),
            child: NotFoundWidget(
              title: 'Nobody yet',
              message: 'Find customers in your categories and ask them to '
                  'sync.',
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: recent.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final entry = recent[index];

              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(kDefaultBorderRadius),
                  border: Border.all(
                    color: theme.dividerColor.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    NeloAvatar(name: entry.name, size: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.name,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          if (entry.city != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              entry.city!,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.5),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Text(
                      DateFormat('d MMM').format(entry.syncedAt),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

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
