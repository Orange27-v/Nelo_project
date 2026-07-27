import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/business/widgets/business_app_bar_actions.dart';

class BusinessDiscoverScreen extends StatelessWidget {
  const BusinessDiscoverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Discover Customers'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: const [BusinessAppBarActions()],
      ),
      body: Center(
        child: Padding(
            padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.people_outline, size: 80, color: Colors.grey),
              const SizedBox(height: 24),
              Text(
                'Find New Customers',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text(
                'Connect with users in your area and grow your business network.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 32),
              CustomButton.primary(
                text: 'Explore Leads',
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }
}
