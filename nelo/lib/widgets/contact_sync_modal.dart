import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/repositories/sync_repository.dart';
import 'package:nelo/logic/blocs/user/contact_sync/contact_sync_bloc.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/services/device_contacts.dart';

/// The sync flow, as the customer experiences it.
///
/// Two entry points, and they end in different places on purpose:
///
/// * [request] — the customer asks a business. Ends at "request sent". Nothing
///   is exchanged, nothing is owed, and the modal must not say "synced".
/// * [accept] — the customer accepts a merchant's ask. Ends with the merchant
///   in the phone's address book, which is the thing the merchant paid for.
///
/// A failed contact write gets its own screen rather than a toast, because the
/// connection and the reward are already open by then and the person needs to
/// be able to fix it rather than just be told.
class ContactSyncModal extends StatelessWidget {
  const ContactSyncModal._();

  /// The customer reaching out, from Discover or a story.
  static Future<bool?> request(
    BuildContext context, {
    required int businessId,
    required String businessName,
  }) =>
      _show(
        context,
        ContactSyncBloc(
          syncs: context.read<SyncRepository>(),
          contacts: context.read<DeviceContacts>(),
        )..add(SyncRequested(
            businessId: businessId,
            businessName: businessName,
          )),
      );

  /// The customer accepting. This is the one that writes a contact.
  static Future<bool?> accept(
    BuildContext context, {
    required int requestId,
    required String businessName,
  }) =>
      _show(
        context,
        ContactSyncBloc(
          syncs: context.read<SyncRepository>(),
          contacts: context.read<DeviceContacts>(),
        )..add(SyncAccepted(
            requestId: requestId,
            businessName: businessName,
          )),
      );

  /// Resolves true when something changed on the server, so the caller knows
  /// whether its list is stale.
  static Future<bool?> _show(BuildContext context, ContactSyncBloc bloc) =>
      showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: const ContactSyncModal._(),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ContactSyncBloc, ContactSyncState>(
      listener: (context, state) {
        switch (state.stage) {
          case ContactSyncStage.synced:
          case ContactSyncStage.requested:
            // Long enough for the tick to play, and no longer.
            Future.delayed(const Duration(milliseconds: 1400), () {
              if (context.mounted) Navigator.of(context).pop(true);
            });

          case ContactSyncStage.failed:
            Navigator.of(context).pop(false);
            AppToast.show(
              context,
              message: state.message ?? 'That did not go through.',
              type: ToastType.error,
            );

          case ContactSyncStage.writeFailed:
          case ContactSyncStage.idle:
          case ContactSyncStage.submitting:
          case ContactSyncStage.writing:
            break;
        }
      },
      builder: (context, state) => PopScope(
        // Nothing here is safe to abandon halfway: the accept is a server
        // transaction and the write is the reason for it.
        canPop: false,
        child: Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(scale: animation, child: child),
              ),
              child: switch (state.stage) {
                ContactSyncStage.synced => _Done(
                    key: const ValueKey('synced'),
                    title: 'Synced',
                    message: '${state.businessName} is now saved in your '
                        'contacts. Keep the connection and your reward clears '
                        'in $kEarningsClearanceDays days.',
                  ),
                ContactSyncStage.requested => _Done(
                    key: const ValueKey('requested'),
                    title: 'Request sent',
                    message: 'We have asked ${state.businessName} to sync. '
                        'Nothing is exchanged until they accept.',
                  ),
                ContactSyncStage.writeFailed => _WriteFailed(
                    key: const ValueKey('write-failed'),
                    message: state.message ??
                        'We could not save the contact to your phone.',
                    onRetry: () => context
                        .read<ContactSyncBloc>()
                        .add(const ContactWriteRetried()),
                    // The connection is real and the reward is running, so
                    // leaving is allowed — it is the address book that is
                    // outstanding, and the Syncs tab will offer it again.
                    onLater: () => Navigator.of(context).pop(true),
                  ),
                _ => _Working(
                    key: const ValueKey('working'),
                    title: state.stage == ContactSyncStage.writing
                        ? 'Saving contact'
                        : 'Syncing ${state.businessName}',
                    message: state.stage == ContactSyncStage.writing
                        ? 'Adding ${state.businessName} to your phone.'
                        : 'One moment.',
                  ),
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Working extends StatelessWidget {
  const _Working({super.key, required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 120,
          child: Lottie.asset(
            'assets/animations/green_loading_animation.json',
            delegates: LottieDelegates(
              values: [
                ValueDelegate.color(
                  const ['**'],
                  value: theme.colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({super.key, required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 120,
          child: Lottie.asset(
            'assets/animations/checkmark_animation.json',
            repeat: false,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}

/// The sync landed but the address book did not.
///
/// Stated plainly rather than smoothed over: the merchant has been charged for
/// a contact that is not on this phone yet, and the person is the only one who
/// can grant the permission that fixes it.
class _WriteFailed extends StatelessWidget {
  const _WriteFailed({
    super.key,
    required this.message,
    required this.onRetry,
    required this.onLater,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.contact_page_outlined,
          size: 44,
          color: theme.colorScheme.error,
        ),
        const SizedBox(height: 16),
        Text(
          'Synced, but not saved',
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          '$message\n\nYour reward is running either way — you can finish '
          'saving from the Syncs tab.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 20),
        CustomButton.primary(text: 'Try again', onPressed: onRetry),
        const SizedBox(height: 8),
        TextButton(onPressed: onLater, child: const Text('Not now')),
      ],
    );
  }
}
