import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_client.dart';
import 'package:nelo/data/repositories/business_repository.dart';
import 'package:nelo/data/repositories/discovery_repository.dart';
import 'package:nelo/data/repositories/onboarding_repository.dart';
import 'package:nelo/data/repositories/session_repository.dart';
import 'package:nelo/data/repositories/sync_repository.dart';
import 'package:nelo/data/repositories/wallet_repository.dart';
import 'package:nelo/data/token_store.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';
import 'package:nelo/logic/blocs/app/app_state.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_bloc.dart';
import 'package:nelo/logic/blocs/business/business_bloc.dart';
import 'package:nelo/logic/blocs/business/business_home_bloc.dart';
import 'package:nelo/logic/blocs/business/business_syncs_bloc.dart';
import 'package:nelo/logic/blocs/business/stories_bloc.dart';
import 'package:nelo/logic/blocs/home/home_bloc.dart';
import 'package:nelo/logic/blocs/leads/leads_bloc.dart';
import 'package:nelo/logic/blocs/navigation/navigation_bloc.dart';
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
import 'package:nelo/screens/user/dashboard/dashboard_screen.dart';
import 'package:nelo/services/device_contacts.dart';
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
  late final ApiClient _api = ApiClient(
    tokens: _tokens,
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
  late final AppBloc _appBloc = AppBloc(sessions: _sessions)
    ..add(const AppStarted());

  @override
  void dispose() {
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
        RepositoryProvider<DeviceContacts>.value(value: _contacts),
      ],
      child: MultiBlocProvider(
        providers: [
          // Root router.
          BlocProvider.value(value: _appBloc),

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
          title: 'Nelo',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: const _AppRouter(),
        ),
      ),
    );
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
