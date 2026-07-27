import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/navigation/navigation_bloc.dart';
import 'package:nelo/logic/blocs/navigation/navigation_event.dart';
import 'package:nelo/logic/blocs/navigation/navigation_state.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/widgets/bottom_navigation.dart';
import 'package:nelo/screens/user/widgets/home_screen.dart';
import 'package:nelo/screens/user/discover_screen/discover_screen.dart';
import 'package:nelo/screens/user/syncs_screen/syncs_screen.dart';
import 'package:nelo/screens/user/profile/profile_screen.dart';
import 'package:nelo/screens/user/wallet_screen/wallet_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      const HomeScreen(),
      DiscoverScreen(
          onBackToHome: () =>
              context.read<NavigationBloc>().add(const UserTabChanged(0))),
      SyncsScreen(
          onBack: () =>
              context.read<NavigationBloc>().add(const UserTabChanged(0))),
      WalletScreen(
          onBack: () =>
              context.read<NavigationBloc>().add(const UserTabChanged(0))),
      const ProfileScreen(),
    ];

    return BlocBuilder<NavigationBloc, NavigationState>(
      builder: (context, state) {
        return Scaffold(
          body: screens[state.userIndex],
          bottomNavigationBar: BottomNavigation(
            currentIndex: state.userIndex,
            onItemTapped: (index) =>
                context.read<NavigationBloc>().add(UserTabChanged(index)),
            onSettingsTapped: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
            },
          ),
        );
      },
    );
  }
}
