import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/user/contact_sync/contact_sync_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_event.dart';
import 'package:nelo/models/pending_reward.dart';
import 'package:nelo/screens/headers/headers.dart';

/// Modal dialog driven by [ContactSyncBloc].
/// Shows loading spinner during under-the-hood sync, transitions smoothly
/// to checkmark Lottie animation upon completion, and auto-dismisses.
class ContactSyncModal extends StatelessWidget {
  final Map<String, dynamic> businessData;

  /// Wallet to open a reward against when the sync lands, or null when this
  /// sync earns nothing. Captured from the caller rather than looked up here,
  /// because the dialog builds under the Navigator and the caller is the only
  /// one that knows whether the person syncing is the customer.
  final WalletBloc? rewardWallet;

  const ContactSyncModal({
    super.key,
    required this.businessData,
    this.rewardWallet,
  });

  /// Static helper to trigger the contact sync flow modal from anywhere in the app
  ///
  /// [opensReward] must be stated at every call site. Only the customer
  /// syncing with a business earns anything — a business syncing from its own
  /// dashboard is the paying side, and defaulting either way would eventually
  /// pay the wrong person.
  static Future<void> show(
    BuildContext context,
    Map<String, dynamic> businessData, {
    required bool opensReward,
  }) {
    final rewardWallet = opensReward ? context.read<WalletBloc>() : null;

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (modalContext) {
        return BlocProvider(
          create: (_) => ContactSyncBloc()
            ..add(StartContactSync(businessData)),
          child: ContactSyncModal(
            businessData: businessData,
            rewardWallet: rewardWallet,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final businessName = businessData['name']?.toString() ?? 'Business';

    return BlocConsumer<ContactSyncBloc, ContactSyncState>(
      listener: (context, state) {
        if (state is ContactSyncSuccess) {
          // Opens the clearance window. Deliberately credits nothing: the
          // reward is for a connection that lasts, so it is only earned if
          // this is still standing in kEarningsClearanceDays' time.
          rewardWallet?.add(SyncConfirmed(
            businessId: businessIdFrom(businessData),
            businessName: businessName,
            syncedAt: DateTime.now(),
          ));

          // Wait 1.5 seconds for checkmark animation to play then close modal
          Future.delayed(const Duration(milliseconds: 1500), () {
            if (context.mounted) {
              Navigator.of(context).pop();
              CustomSnackBar.show(
                context,
                message: '$businessName synced successfully!',
                contentType: ContentType.success,
              );
            }
          });
        } else if (state is ContactSyncFailure) {
          Navigator.of(context).pop();
          CustomSnackBar.show(
            context,
            message: state.message,
            contentType: ContentType.failure,
          );
        }
      },
      builder: (context, state) {
        final isSuccess = state is ContactSyncSuccess;

        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: animation,
                    child: child,
                  ),
                );
              },
              child: isSuccess
                  ? Column(
                      key: const ValueKey('success_content'),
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
                          'Synced Successfully!',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$businessName is now synced with your device.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      key: const ValueKey('loading_content'),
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
                          'Syncing $businessName',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Connecting and syncing contacts under the hood...',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}
