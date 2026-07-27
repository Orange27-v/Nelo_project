import 'package:nelo/screens/headers/headers.dart';

class BusinessBalanceCard extends StatefulWidget {
  const BusinessBalanceCard({super.key});

  @override
  BusinessBalanceCardState createState() => BusinessBalanceCardState();
}

class BusinessBalanceCardState extends State<BusinessBalanceCard> {
  bool _isVisible = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ClipRRect(
      // Matching BusinessSummaryCard radius usually, but User is 8. User is 8. Let's stick to User's 8 or Business 16? User said "copy a copy", implies exact copy. User BalanceCard uses 8. But BusinessSummaryCard used 16. I will use 16 to look nicer or 8 to match User? User dashboard looks premium. I'll use 16 as it is standard in this app for big cards. Wait, User BalanceCard uses 8. I will use 8 to be an exact copy as requested.
      // actually User BalanceCard uses 8. I will use 8.
      borderRadius: BorderRadius.circular(8),
      child: Stack(
        children: [
          Positioned.fill(
            child: SvgPicture.asset(
              'assets/images/dashboard.svg',
              fit: BoxFit.cover,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      _isVisible ? '₦45,000.00' : '****',
                      style: theme.textTheme.displayMedium?.copyWith(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        _isVisible
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: Colors.white,
                        size: 24,
                      ),
                      onPressed: () {
                        setState(() {
                          _isVisible = !_isVisible;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Balance',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
