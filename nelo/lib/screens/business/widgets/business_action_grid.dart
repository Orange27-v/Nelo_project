import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/business/promotions/business_promotion_screen.dart';
import 'package:nelo/screens/business/wallet/business_wallet_screen.dart';
import 'package:nelo/screens/business/syncs/business_syncs_screen.dart';
import 'package:nelo/screens/business/analytics/business_analytics_screen.dart';

class BusinessActionGrid extends StatelessWidget {
  const BusinessActionGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 4,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      children: [
        _buildActionItem(
          context,
          'Promote',
          Icons.campaign,
          const Color(0xFF6C63FF),
          () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const BusinessPromotionScreen()),
            );
          },
        ),
        _buildActionItem(
          context,
          'Insights',
          Icons.show_chart,
          const Color(0xFF4CAF50),
          () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const BusinessAnalyticsScreen()),
            );
          },
        ),
        _buildActionItem(
          context,
          'Syncs',
          Icons.sync,
          const Color(0xFFFFB347),
          () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const BusinessSyncsScreen()),
            );
          },
        ),
        _buildActionItem(
          context,
          'Wallet',
          Icons.account_balance_wallet,
          const Color(0xFF2196F3),
          () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const BusinessWalletScreen()),
            );
          },
        ),
        _buildActionItem(
          context,
          'Electricity',
          Icons.lightbulb_outline,
          Colors.amber,
          () {},
        ),
        _buildActionItem(
          context,
          'Airtime',
          Icons.phone_android,
          Colors.blue,
          () {},
        ),
        _buildActionItem(
          context,
          'Data',
          Icons.wifi,
          Colors.cyan,
          () {},
        ),
        _buildActionItem(
          context,
          'Help',
          Icons.help_outline,
          const Color(0xFF9C27B0),
          () {},
        ),
      ],
    );
  }

  Widget _buildActionItem(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 20,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 10,
                ),
          ),
        ],
      ),
    );
  }
}
