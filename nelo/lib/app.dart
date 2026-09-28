import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_client.dart';
import 'package:nelo/data/repositories/app_repository.dart';
import 'package:nelo/data/repositories/business_repository.dart';
import 'package:nelo/data/repositories/discovery_repository.dart';
import 'package:nelo/data/repositories/notification_repository.dart';
import 'package:nelo/data/repositories/onboarding_repository.dart';
import 'package:nelo/data/repositories/session_repository.dart';
import 'package:nelo/data/repositories/sync_repository.dart';
import 'package:nelo/data/repositories/wallet_repository.dart';
import 'package:nelo/data/token_store.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';
import 'package:nelo/logic/blocs/app/app_state.dart';
import 'package:nelo/logic/blocs/app_update/app_update_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_bloc.dart';
import 'package:nelo/logic/blocs/business/business_bloc.dart';
import 'package:nelo/logic/blocs/business/business_home_bloc.dart';
import 'package:nelo/logic/blocs/business/business_syncs_bloc.dart';
import 'package:nelo/logic/blocs/business/stories_bloc.dart';
import 'package:nelo/logic/blocs/home/home_bloc.dart';
import 'package:nelo/logic/blocs/leads/leads_bloc.dart';
import 'package:nelo/logic/blocs/navigation/navigation_bloc.dart';
import 'package:nelo/logic/blocs/notifications/notification_bloc.dart';
import 'package:nelo/logic/notification_router.dart';
import 'package:nelo/logic/blocs/sync/sync_bloc.dart';
import 'package:nelo/logic/blocs/user/user_bloc.dart';
import 'package:nelo/logic/blocs/wallet/business_wallet_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/screens/auth/business/business_auth_flow.dart';
import 'package:nelo/screens/auth/user/user_auth_flow.dart';
import 'package:nelo/screens/business/business_dashboard.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/onboarding/onboarding_screen.dart';
import 'package:nelo/screens/onboarding/role_selection_screen.dart';
import 'package:nelo/screens/shared/bootstrap_error_screen.dart';
import 'package:nelo/screens/shared/splash_screen.dart';
import 'package:nelo/screens/shared/update_required_screen.dart';
import 'package:nelo/screens/user/dashboard/dashboard_screen.dart';
import 'package:nelo/services/device_contacts.dart';
import 'package:nelo/services/device_identity_service.dart';
import 'package:nelo/services/push_service.dart';
import 'package:nelo/services/tus_uploader.dart';

class NeloApp extends StatefulWidget {
  const NeloApp({super.key});

  @override
  State<NeloApp> createState() => _NeloAppState();
}

class _NeloAppState extends State<NeloApp> {
  /// Built once and held for the life of the app.
  ///
  /// The client needs to tell the router when a token has been rejected, and
  /// the router needs the repository that holds the token — so they are
  /// constructed together here rather than injected in a circle.
  late final TokenStore _tokens = TokenStore();
  late final DeviceIdentityService _deviceIdentity = DeviceIdentityService();
  late final ApiClient _api = ApiClient(
    tokens: _tokens,
    deviceIdentity: _deviceIdentity,
    onSessionExpired: () => _appBloc.add(const SessionExpired()),
  );
  late final SessionRepository _sessions =
      SessionRepository(api: _api, tokens: _tokens);
  late final OnboardingRepository _onboarding = OnboardingRepository(api: _api);
  late final BusinessRepository _business = BusinessRepository(api: _api);
  late final DiscoveryRepository _discovery = DiscoveryRepository(api: _api);
  late final SyncRepository _syncs = SyncRepository(api: _api);

  /// The device address book — the thing a merchant is actually paying for.
  /// Injected rather than reached for statically so a test can prove the sync
  /// flow without a real phone attached.
  final DeviceContacts _contacts = const FlutterDeviceContacts();

  /// Resumable uploads go straight to Bunny — a forty-megabyte video has no
  /// business passing through our own server.
  final TusUploader _uploader = TusUploader();
  late final WalletRepository _wallets = WalletRepository(api: _api);
  late final NotificationRepository _notifications =
      NotificationRepository(api: _api);

  /// Push is a courtesy on top of the inbox, never a substitute for it — so
  /// this is allowed to fail quietly and the app carries on.
  late final PushService _push = PushService(notifications: _notifications);

  late final NotificationBloc _notificationBloc =
      NotificationBloc(notifications: _notifications);

  /// So a push tapped from outside the widget tree still has a context to
  /// route with.
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final AppBloc _appBloc = AppBloc(sessions: _sessions)
    ..add(const AppStarted());

  /// Whether this build may still run.
  ///
  /// Started alongside the session rather than after it: a build too old to be
  /// trusted has to be stoppable before anybody signs in, not once they have.
  late final AppRepository _app = AppRepository(api: _api);
  late final AppUpdateBloc _updateBloc = AppUpdateBloc(app: _app)
    ..add(const UpdateCheckRequested());

  /// Push follows the session rather than the app.
  ///
  /// Registered once somebody is actually signed in — a token belongs to an
  /// account, and registering before that would attach this device to
  /// whoever signs in next. Withdrawn on sign-out for the same reason.
  StreamSubscription<AppState>? _sessionWatch;

  @override
  void initState() {
    super.initState();

    _push.onReceived = () => _notificationBloc.add(const PushReceived());

    // A tapped push lands on the same screen the inbox would send them to.
    // Held here rather than in the router because this is the one place that
    // knows which dashboard is up.
    _push.onOpened = (route) {
      final context = _navigatorKey.currentContext;

      if (context == null || !context.mounted) return;

      NotificationRouter.go(
        context,
        route: route,
        isBusiness: _appBloc.state.stage == AppStage.businessDashboard,
      );
    };

    var wasSignedIn = false;

    _sessionWatch = _appBloc.stream.listen((state) {
      final isSignedIn = state.stage == AppStage.customerDashboard ||
          state.stage == AppStage.businessDashboard;

      if (isSignedIn == wasSignedIn) return;

      wasSignedIn = isSignedIn;

      if (isSignedIn) {
        _push.start();
        _notificationBloc.add(const UnreadCountRequested());
      } else {
        // Without this, the next person to use a shared phone receives the
        // last person's notifications.
        _push.stop();
      }
    });
  }

  @override
  void dispose() {
    _sessionWatch?.cancel();
    _notificationBloc.close();
    _updateBloc.close();
    _appBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: _api),
        RepositoryProvider.value(value: _tokens),
        RepositoryProvider.value(value: _sessions),
        RepositoryProvider.value(value: _onboarding),
        RepositoryProvider.value(value: _business),
        RepositoryProvider.value(value: _discovery),
        RepositoryProvider.value(value: _syncs),
        RepositoryProvider.value(value: _wallets),
        RepositoryProvider.value(value: _notifications),
        RepositoryProvider<DeviceContacts>.value(value: _contacts),
      ],
      child: MultiBlocProvider(
        providers: [
          // Root router.
          BlocProvider.value(value: _appBloc),
          BlocProvider.value(value: _updateBloc),

          // Two independent auth journeys. Neither can see the other's state.
          BlocProvider(
            create: (_) =>
                UserAuthBloc(sessions: _sessions, onboarding: _onboarding),
          ),
          BlocProvider(
            create: (_) =>
                BusinessAuthBloc(sessions: _sessions, onboarding: _onboarding),
          ),

          // Post-auth app state.
          BlocProvider(create: (_) => NavigationBloc()),
          BlocProvider.value(value: _notificationBloc),
          BlocProvider(create: (_) => HomeBloc(discovery: _discovery)),
          BlocProvider(
            create: (_) => SyncBloc(syncs: _syncs, contacts: _contacts),
          ),
          BlocProvider(
            create: (_) => WalletBloc(wallet: _wallets)
              ..add(const WalletRequested()),
          ),
          // The merchant's wallet is a different account with opposite rules
          // — money in by top-up, out by sync, never paid back — so it gets
          // its own bloc rather than sharing the customer's.
          BlocProvider(
            create: (_) => BusinessWalletBloc(business: _business),
          ),
          BlocProvider(
            create: (_) =>
                UserBloc(onboarding: _onboarding, sessions: _sessions),
          ),
          BlocProvider(
            create: (_) =>
                BusinessBloc(business: _business, sessions: _sessions),
          ),
          BlocProvider(
            create: (_) =>
                StoriesBloc(business: _business, uploader: _uploader),
          ),
          BlocProvider(create: (_) => LeadsBloc(business: _business)),
          BlocProvider(create: (_) => BusinessHomeBloc(business: _business)),
          BlocProvider(
            create: (_) =>
                BusinessSyncsBloc(business: _business, contacts: _contacts),
          ),
        ],
        child: MaterialApp(
          navigatorKey: _navigatorKey,
          title: 'Nelo',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,

          // The update gate goes in `builder`, not `home`. `builder` wraps
          // every route including pushed ones, so a sheet or a profile page
          // that was open when a block arrived is covered too — whereas
          // wrapping `home` would leave anything pushed sitting on top of the
          // very screen nobody is supposed to get past.
          builder: (context, child) => _UpdateGate(child: child),
          home: const _AppRouter(),
        ),
      ),
    );
  }
}

/// Stops a build that is too old to run.
///
/// Wraps the whole app from `MaterialApp.builder`, so it covers pushed routes
/// as well as the one the router chose. Nothing below it is built while a
/// block is in force — not a sheet, not a dialog, not the screen somebody was
/// halfway through.
///
/// It also re-checks on resume. The bloc's timer catches a phone left open;
/// this catches the far commoner case of somebody coming back to the app
/// after an admin has published a block.
class _UpdateGate extends StatefulWidget {
  const _UpdateGate({required this.child});

  final Widget? child;

  @override
  State<_UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<_UpdateGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<AppUpdateBloc>().add(const UpdateCheckRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppUpdateBloc>().state;

    // Held on the splash until the first check has finished, so a blocked
    // build never gets a window — between the session resolving and the floor
    // arriving — in which the app is briefly usable. The bloc gives that check
    // a few seconds and then gives up, so a launch with no signal is not held
    // here waiting for an answer that is not coming.
    if (!state.hasChecked) return const SplashScreen();

    if (!state.isBlocked) return widget.child ?? const SizedBox.shrink();

    return UpdateRequiredScreen(update: state.update);
  }
}

/// Top-level router.
///
/// Decides *which* surface is showing and nothing else. Each auth flow owns
/// its own steps, so a change to the customer funnel cannot reach the
/// business funnel or vice versa.
///
/// It also owns the wallet refresh on resume, because it is the one widget
/// that outlives every screen a reward could be earned or lost on.
class _AppRouter extends StatefulWidget {
  const _AppRouter();

  @override
  State<_AppRouter> createState() => _AppRouterState();
}

class _AppRouterState extends State<_AppRouter> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Rewards mature against the server's clock, and its sweep runs on a
  /// schedule — never against this device's clock, which somebody can move.
  /// Refetching on resume is what stops a customer opening the wallet to money
  /// that cleared while the phone was in a pocket.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<WalletBloc>().add(const WalletRequested(silent: true));

      // A push may have arrived while the app was closed, and the badge is on
      // every header.
      context
          .read<NotificationBloc>()
          .add(const UnreadCountRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppBloc, AppState>(
      builder: (context, state) {
        switch (state.stage) {
          case AppStage.splash:
            return const SplashScreen();

          case AppStage.onboarding:
            return const OnboardingScreen();

          case AppStage.roleSelection:
            return const RoleSelectionScreen();

          case AppStage.customerAuth:
            return const UserAuthFlow();

          case AppStage.businessAuth:
            return const BusinessAuthFlow();

          case AppStage.customerDashboard:
            return const DashboardScreen();

          case AppStage.businessDashboard:
            return const BusinessDashboard();

          case AppStage.bootstrapError:
            return BootstrapErrorScreen(
              message: state.bootstrapMessage ??
                  'Check your connection and try again.',
              onRetry: () =>
                  context.read<AppBloc>().add(const BootstrapRetried()),
              onSignOut: () => context.read<AppBloc>().add(const SignedOut()),
            );
        }
      },
    );
  }
}
