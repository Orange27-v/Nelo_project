import 'package:nelo/screens/auth/shared/funnel_scaffold.dart';
import 'package:nelo/screens/headers/headers.dart';

/// A single permission request step, shared by both funnels.
///
/// Reports the outcome rather than navigating itself — each flow decides
/// what a denial means. Contacts is load-bearing for the customer payout
/// mechanic, so a denial is recorded and surfaced later rather than
/// silently swallowed.
class PermissionStepScreen extends StatefulWidget {
  final Permission permission;
  final IconData icon;
  final String title;
  final String body;
  final String allowLabel;
  final Color accent;
  final int step;
  final int totalSteps;
  final VoidCallback onBack;

  /// Called with the result. Always called — allow or skip.
  final ValueChanged<bool> onAnswered;

  const PermissionStepScreen({
    super.key,
    required this.permission,
    required this.icon,
    required this.title,
    required this.body,
    required this.allowLabel,
    required this.accent,
    required this.step,
    required this.totalSteps,
    required this.onBack,
    required this.onAnswered,
  });

  @override
  State<PermissionStepScreen> createState() => _PermissionStepScreenState();
}

class _PermissionStepScreenState extends State<PermissionStepScreen> {
  bool _isRequesting = false;

  Future<void> _request() async {
    if (_isRequesting) return;
    setState(() => _isRequesting = true);

    final status = await widget.permission.request();
    if (!mounted) return;

    setState(() => _isRequesting = false);
    widget.onAnswered(status.isGranted);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return FunnelScaffold(
      step: widget.step,
      totalSteps: widget.totalSteps,
      onBack: widget.onBack,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomButton(
            text: widget.allowLabel,
            color: widget.accent,
            textColor: kWhiteColor,
            onPressed: _isRequesting ? null : _request,
          ),
          TextButton(
            onPressed:
                _isRequesting ? null : () => widget.onAnswered(false),
            child: Text(
              'Maybe later',
              style: textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 48),
          Icon(widget.icon, size: 96, color: widget.accent),
          const SizedBox(height: 32),
          Text(
            widget.title,
            style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            widget.body,
            style: textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
