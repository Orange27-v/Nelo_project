import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';
import 'package:nelo/logic/blocs/app/app_state.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_bloc.dart';
import 'package:nelo/logic/blocs/business/business_bloc.dart';
import 'package:nelo/logic/blocs/business/business_event.dart';
import 'package:nelo/logic/blocs/leads/leads_bloc.dart';
import 'package:nelo/logic/blocs/leads/leads_event.dart';
import 'package:nelo/logic/blocs/navigation/navigation_bloc.dart';
import 'package:nelo/logic/blocs/user/user_bloc.dart';
import 'package:nelo/logic/blocs/user/user_event.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_event.dart';
import 'package:nelo/screens/auth/business/business_auth_flow.dart';
import 'package:nelo/screens/auth/user/user_auth_flow.dart';
import 'package:nelo/screens/business/business_dashboard.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/onboarding/onboarding_screen.dart';
import 'package:nelo/screens/onboarding/role_selection_screen.dart';
import 'package:nelo/screens/shared/splash_screen.dart';
import 'package:nelo/screens/user/dashboard/dashboard_screen.dart';

class NeloApp extends StatelessWidget {
  const NeloApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // Root router.
        BlocProvider(create: (_) => AppBloc()..add(const AppStarted())),

        // Two independent auth journeys. Neither can see the other's state.
        BlocProvider(create: (_) => UserAuthBloc()),
        BlocProvider(create: (_) => BusinessAuthBloc()),

        // Post-auth app state.
        BlocProvider(create: (_) => NavigationBloc()),
        // The sweep runs at launch as well as on resume: a wallet loaded on a
        // device that has been shut for a week must not show week-old rewards
        // still sitting in pending.
        BlocProvider(
          create: (_) => WalletBloc()
            ..add(LoadWallet())
            ..add(const ClearanceChecked()),
        ),
        BlocProvider(create: (_) => UserBloc()..add(LoadUserProfile())),
        BlocProvider(create: (_) => BusinessBloc()..add(LoadBusinessProfile())),
        BlocProvider(create: (_) => LeadsBloc()..add(LoadLeads())),
      ],
      child: MaterialApp(
        title: 'Nelo',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        home: const _AppRouter(),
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
/// It also owns the clearance sweep, because it is the one widget that
/// outlives every screen a reward could be earned or lost on.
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

  /// Rewards mature against the wall clock, so a window can close while the
  /// app is backgrounded. Sweeping on resume is what stops a customer opening
  /// the wallet to money that should already have cleared.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<WalletBloc>().add(const ClearanceChecked());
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
        }
      },
    );
  }
}
