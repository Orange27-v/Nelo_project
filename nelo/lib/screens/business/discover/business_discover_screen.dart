import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/business/business_home_bloc.dart';
import 'package:nelo/logic/blocs/leads/leads_bloc.dart';
import 'package:nelo/models/lead.dart';
import 'package:nelo/screens/business/discover/bulk_sync_result_sheet.dart';
import 'package:nelo/screens/business/widgets/business_app_bar_actions.dart';
import 'package:nelo/screens/headers/headers.dart';

/// Find customers to ask.
///
/// Every person here has already opted into a category this business targets —
/// the server enforces that, and it is the whole basis on which asking is
/// allowed at all. The filters below narrow that set; nothing on this screen
/// can widen it.
///
/// No row carries a phone number, and none can: the number is released at
/// mutual acceptance, with a disclosure recorded. What a merchant is buying is
/// permission, not a list.
class BusinessDiscoverScreen extends StatefulWidget {
  const BusinessDiscoverScreen({super.key});

  @override
  State<BusinessDiscoverScreen> createState() => _BusinessDiscoverScreenState();
}

class _BusinessDiscoverScreenState extends State<BusinessDiscoverScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<LeadsBloc>().add(const LeadsRequested());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search() {
    context.read<LeadsBloc>().add(
          LeadsRequested(search: _searchController.text.trim()),
        );
  }

  Future<void> _refresh() async {
    _search();

    await context
        .read<LeadsBloc>()
        .stream
        .firstWhere((state) => !state.isLoading);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<LeadsBloc, LeadsState>(
      listenWhen: (previous, current) =>
          (current.message != null && previous.message != current.message) ||
          (current.result != null && previous.result != current.result),
      listener: (context, state) {
        final result = state.result;

        if (result != null) {
          // The dashboard's counts and the balance both moved.
          context
              .read<BusinessHomeBloc>()
              .add(const BusinessHomeRequested(silent: true));

          BulkSyncResultSheet.show(context, result: result, leads: state.leads);

          return;
        }

        AppToast.show(
          context,
          message: state.message!,
          type: ToastType.error,
        );
      },
      builder: (context, state) => Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: CustomAppBar(
          title: state.hasSelection
              ? '${state.selected.length} selected'
              : 'Find customers',
          showBackButton: false,
          actions: state.hasSelection
              ? [
                  TextButton(
                    onPressed: () => context
                        .read<LeadsBloc>()
                        .add(const LeadSelectionCleared()),
                    child: const Text('Clear'),
                  ),
                ]
              : const [BusinessAppBarActions()],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  hintText: 'Search by name',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kDefaultBorderRadius),
                  ),
                ),
              ),
            ),
            const _AudienceNote(),
            Expanded(
              child: switch (state.status) {
                LeadsStatus.initial || LeadsStatus.loading =>
                  const Center(child: CircularProgressIndicator()),
                LeadsStatus.failed => _CouldNotLoad(
                    message:
                        state.message ?? 'Check your connection and try again.',
                    onRetry: _search,
                  ),
                LeadsStatus.ready => state.leads.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 32),
                          child: NotFoundWidget(
                            title: 'Nobody matches yet',
                            message: 'Only customers who chose one of your '
                                'categories appear here. Widen your audience '
                                'in settings to reach more people.',
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _refresh,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: state.leads.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final lead = state.leads[index];

                            return _LeadRow(
                              lead: lead,
                              isSelected: state.selected.contains(lead.id),
                              onTap: () => context
                                  .read<LeadsBloc>()
                                  .add(LeadSelectionToggled(lead.id)),
                            );
                          },
                        ),
                      ),
              },
            ),
          ],
        ),
        floatingActionButton: state.hasSelection
            ? _SyncBar(
                count: state.selected.length,
                isSubmitting: state.isSubmitting,
                onSync: () =>
                    context.read<LeadsBloc>().add(const SelectedLeadsSynced()),
              )
            : null,
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      ),
    );
  }
}

/// Says the quiet part out loud.
///
/// A merchant who does not understand why a list is short will conclude the
/// product is empty. The real answer — these are people who chose your
/// categories — is also the reassuring one, and it points at the fix.
class _AudienceNote extends StatelessWidget {
  const _AudienceNote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Icon(
            Icons.shield_outlined,
            size: 14,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Only customers who chose your categories can be asked.',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeadRow extends StatelessWidget {
  const _LeadRow({
    required this.lead,
    required this.isSelected,
    required this.onTap,
  });

  final Lead lead;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? kBusinessAccent.withValues(alpha: 0.06)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(kDefaultBorderRadius),
          border: Border.all(
            color: isSelected
                ? kBusinessAccent.withValues(alpha: 0.5)
                : theme.dividerColor.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          children: [
            NeloAvatar(name: lead.name, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lead.name,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  if (lead.location.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      lead.location,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                  if (lead.interests.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        for (final interest in lead.interests.take(3))
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              interest,
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Checkbox(
              value: isSelected,
              onChanged: (_) => onTap(),
              activeColor: kBusinessAccent,
            ),
          ],
        ),
      ),
    );
  }
}

/// The cost is on the button, not behind it.
class _SyncBar extends StatelessWidget {
  const _SyncBar({
    required this.count,
    required this.isSubmitting,
    required this.onSync,
  });

  final int count;
  final bool isSubmitting;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BusinessHomeBloc, BusinessHomeState>(
      builder: (context, state) {
        final total = state.wallet.syncPrice * count;
        final affordable = state.wallet.syncsAffordable >= count;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: CustomButton.primary(
            text: isSubmitting
                ? 'Sending…'
                : affordable
                    ? 'Ask $count for ${total.formatGrouped()}'
                    : 'Top up to ask $count',
            // Disabled rather than allowed-then-refused: the server would
            // reject it anyway, and being stopped after tapping is worse than
            // being told before.
            onPressed: isSubmitting || !affordable ? null : onSync,
          ),
        );
      },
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
