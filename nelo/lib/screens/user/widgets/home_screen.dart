import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/widgets/app_bar.dart';
import 'package:nelo/widgets/balance_card.dart';
import 'package:nelo/screens/user/widgets/action_buttons.dart';
import 'package:nelo/screens/user/widgets/discover_businesses.dart';
import 'package:nelo/screens/user/widgets/activity_feed.dart';
import 'package:nelo/screens/user/widgets/info_section.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0.0,
        // Default kToolbarHeight, not the 80 this used to set: the header is
        // 48 tall either way, and the taller bar pushed the settings and bell
        // icons 12 lower than they sit on every screen reached from here.
        // The header carries its own margins. Left at the default 16, AppBar
        // would also reserve 16 on the trailing side, and the settings and
        // bell icons would end up further in than on every other screen.
        titleSpacing: 0,
        title: const DashboardAppBar(isVerified: true),
      ),
      body: const SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: kScreenPadding,
            vertical: 12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BalanceCard(),
              SizedBox(height: 10),
              ActionButtons(),
              SizedBox(height: 10),
              DiscoverBusinesses(),
              SizedBox(height: 10),
              InfoSection(dismissible: false),
              SizedBox(height: 10),
              ActivityFeed(),
              SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
