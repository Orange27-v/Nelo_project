import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/navigation/navigation_bloc.dart';
import 'package:nelo/logic/blocs/navigation/navigation_event.dart';
import 'package:nelo/logic/blocs/navigation/navigation_state.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/business/widgets/business_bottom_navigation.dart';
import 'package:nelo/screens/business/home/business_home_screen.dart';
import 'package:nelo/screens/business/syncs/business_syncs_screen.dart';
import 'package:nelo/screens/business/wallet/business_wallet_screen.dart';
import 'package:nelo/screens/business/analytics/business_analytics_screen.dart';
import 'package:nelo/screens/business/profile/business_profile_screen.dart';

class BusinessDashboard extends StatelessWidget {
  const BusinessDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      const BusinessHomeScreen(),
      const BusinessAnalyticsScreen(),
      const BusinessSyncsScreen(),
      const BusinessWalletScreen(),
      const BusinessProfileScreen(),
    ];

    return BlocBuilder<NavigationBloc, NavigationState>(
      builder: (context, state) {
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          resizeToAvoidBottomInset: false,
          body: IndexedStack(
            index: state.businessIndex,
            children: screens,
          ),
          bottomNavigationBar: BusinessBottomNavigation(
            currentIndex: state.businessIndex,
            onItemTapped: (index) =>
                context.read<NavigationBloc>().add(BusinessTabChanged(index)),
          ),
        );
      },
    );
  }
}
