import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/navigation/navigation_bloc.dart';
import 'package:nelo/logic/blocs/navigation/navigation_event.dart';

/// Turns a route the server sent into a screen.
///
/// One place, rather than a switch in the inbox and another in the push
/// handler. The routes are strings the backend chooses — `/wallet`,
/// `/syncs/requests` — and they are matched here rather than parsed, because
/// an unrecognised route must land somewhere sensible instead of throwing at
/// somebody who just tapped a notification.
///
/// This drives the bottom navigation rather than pushing screens. Both
/// dashboards are tab-based, so pushing a wallet on top of a wallet would give
/// somebody a back button to a copy of where they already are.
class NotificationRouter {
  const NotificationRouter._();

  /// Send the app to wherever [route] points.
  ///
  /// [isBusiness] decides which set of tabs is in play — the same account can
  /// be signed in as either, and the server has already scoped the
  /// notification to one of them.
  static void go(
    BuildContext context, {
    required String route,
    required bool isBusiness,
  }) {
    final navigation = context.read<NavigationBloc>();

    final tab = isBusiness ? _businessTab(route) : _customerTab(route);

    // Null means the route is one this version of the app does not know —
    // a notification sent by a newer server, most likely. Staying put is
    // better than guessing, and the inbox row is still there to read.
    if (tab == null) return;

    navigation.add(
      isBusiness ? BusinessTabChanged(tab) : UserTabChanged(tab),
    );
  }

  /// Customer tabs: home, discover, syncs, wallet, profile.
  static int? _customerTab(String route) => switch (route) {
        '/' || '/home' => 0,
        '/discover' => 1,
        final r when r.startsWith('/syncs') => 2,
        final r when r.startsWith('/wallet') => 3,
        final r when r.startsWith('/profile') => 4,
        _ => null,
      };

  /// Business tabs: home, insights, syncs, wallet, profile.
  static int? _businessTab(String route) => switch (route) {
        '/' || '/business' || '/business/home' => 0,
        final r when r.startsWith('/business/insights') => 1,
        final r when r.startsWith('/business/syncs') => 2,
        final r when r.startsWith('/business/wallet') => 3,
        final r when r.startsWith('/business/stories') => 4,
        final r when r.startsWith('/business/profile') => 4,
        _ => null,
      };
}
