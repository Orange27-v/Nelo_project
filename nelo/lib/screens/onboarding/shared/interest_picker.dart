import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/onboarding_repository.dart';
import 'package:nelo/models/interest_option.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/onboarding/shared/interest_selection_view.dart';

/// Fetches the category catalogue and hands it to the picker.
///
/// Shared by both funnels and by both settings screens, so the fetch, the
/// loading state and the retry exist once. The catalogue is cached for the
/// launch inside the repository — it is 210 rows that change about never.
class InterestPicker extends StatefulWidget {
  const InterestPicker({
    super.key,
    required this.onSelectionChanged,
    required this.accent,
    this.initialSelection = const [],
  });

  /// Selected slugs. Slugs, not names — that is what the API writes back.
  final List<String> initialSelection;
  final ValueChanged<List<String>> onSelectionChanged;
  final Color accent;

  @override
  State<InterestPicker> createState() => _InterestPickerState();
}

class _InterestPickerState extends State<InterestPicker> {
  late Future<List<InterestOption>> _catalogue;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _catalogue = context.read<OnboardingRepository>().interests();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<InterestOption>>(
      future: _catalogue,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          final error = snapshot.error;

          return _CatalogueUnavailable(
            message: error is ApiException
                ? error.message
                : 'We could not load the categories.',
            onRetry: () => setState(_load),
          );
        }

        return InterestSelectionView(
          options: snapshot.data ?? const [],
          initialSelection: widget.initialSelection,
          onSelectionChanged: widget.onSelectionChanged,
          accent: widget.accent,
        );
      },
    );
  }
}

/// Without the catalogue there is nothing to choose from, so this is a dead
/// end with a way out rather than an empty grid that looks like a bug.
class _CatalogueUnavailable extends StatelessWidget {
  const _CatalogueUnavailable({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(
            Icons.wifi_off_rounded,
            size: 40,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 16),
          TextButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}
