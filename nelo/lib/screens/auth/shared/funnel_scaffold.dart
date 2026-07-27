import 'package:nelo/screens/headers/headers.dart';

/// Shared chrome for a step inside either signup funnel.
///
/// Both flows show the same progress affordance, but each passes its own
/// step numbers — the customer funnel and the business funnel are separate
/// journeys that happen to share a header style.
class FunnelScaffold extends StatelessWidget {
  /// 1-based position of this step. 0 hides the indicator.
  final int step;

  /// Total steps in *this* funnel.
  final int totalSteps;

  /// Back action. Null hides the back button.
  final VoidCallback? onBack;

  final Widget child;

  /// Pinned to the bottom, outside the scroll area.
  final Widget? footer;

  const FunnelScaffold({
    super.key,
    required this.step,
    required this.totalSteps,
    required this.child,
    this.onBack,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showProgress = step > 0;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: onBack == null
            ? null
            : BackButton(onPressed: onBack),
        title: showProgress ? _ProgressPill(fraction: step / totalSteps) : null,
        actions: showProgress
            ? [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Center(
                    child: Text(
                      '$step / $totalSteps',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ]
            : null,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: child,
              ),
            ),
            if (footer != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: footer!,
              ),
          ],
        ),
      ),
    );
  }
}

/// Rounded progress pill, per reference/state.png — a filled capsule that
/// grows left to right over a light track.
class _ProgressPill extends StatelessWidget {
  final double fraction;

  const _ProgressPill({required this.fraction});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Container(
          height: 8,
          decoration: BoxDecoration(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              width: (width * fraction.clamp(0.0, 1.0)).clamp(8.0, width),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        );
      },
    );
  }
}
