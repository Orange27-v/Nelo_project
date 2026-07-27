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
        toolbarHeight: 80,
        title: const DashboardAppBar(isVerified: true),
      ),
      body: const SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(12),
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
