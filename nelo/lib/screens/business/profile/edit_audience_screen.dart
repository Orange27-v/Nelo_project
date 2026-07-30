import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/onboarding_repository.dart';
import 'package:nelo/logic/blocs/business/business_bloc.dart';
import 'package:nelo/models/interest_option.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/onboarding/shared/interest_selection_view.dart';

/// Who this business is allowed to reach.
///
/// Not a targeting preference — the boundary itself. A merchant may only ask
/// customers whose chosen categories overlap this set, so widening it does not
/// buy reach so much as become eligible for it, and narrowing it genuinely
/// removes people from lead search.
///
/// An empty audience reaches nobody. That is the honest default for a business
/// that has not said who it wants, and it is stated on screen rather than left
/// as a surprising consequence.
class EditAudienceScreen extends StatefulWidget {
  const EditAudienceScreen({super.key});

  @override
  State<EditAudienceScreen> createState() => _EditAudienceScreenState();
}

class _EditAudienceScreenState extends State<EditAudienceScreen> {
  List<InterestOption>? _catalogue;
  List<String> _selected = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final options = await context.read<OnboardingRepository>().interests();

      if (!mounted) return;

      setState(() {
        _catalogue = options;
        _selected = _resolve(options);
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  /// The session carries the merchant's own category as a display name; the
  /// API writes slugs. Resolved against the catalogue rather than guessed at,
  /// because a slug format invented here would silently target nobody.
  List<String> _resolve(List<InterestOption> options) {
    final category = context.read<BusinessBloc>().state.category;

    return options
        .where((option) => option.name == category)
        .map((option) => option.slug)
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final catalogue = _catalogue;

    return BlocConsumer<BusinessBloc, BusinessState>(
      listenWhen: (previous, current) =>
          previous.isSubmitting && !current.isSubmitting,
      listener: (context, state) {
        if (state.message == null) Navigator.of(context).pop();
      },
      builder: (context, state) => Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: CustomAppBar(
          title: 'Target audience',
          showBackButton: true,
          onBackButtonPressed: () => Navigator.of(context).pop(),
        ),
        body: switch ((catalogue, _error)) {
          (null, final String error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(error, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    CustomButton.primary(
                      text: 'Try again',
                      onPressed: () {
                        setState(() => _error = null);
                        _load();
                      },
                    ),
                  ],
                ),
              ),
            ),
          (null, _) => const Center(child: CircularProgressIndicator()),
          (final options?, _) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(
                    _selected.isEmpty
                        ? 'With nothing selected you reach nobody. Choose the '
                            'categories your customers would pick for '
                            'themselves.'
                        : 'You can only ask customers who chose one of these '
                            'categories. Removing one takes them out of your '
                            'lead search.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: _selected.isEmpty ? 0.8 : 0.6,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: InterestSelectionView(
                    options: options,
                    initialSelection: _selected,
                    accent: kBusinessAccent,
                    onSelectionChanged: (slugs) =>
                        setState(() => _selected = slugs),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: CustomButton.primary(
                      text: state.isSubmitting ? 'Saving…' : 'Save',
                      onPressed: state.isSubmitting
                          ? null
                          : () => context
                              .read<BusinessBloc>()
                              .add(BusinessAudienceSubmitted(_selected)),
                    ),
                  ),
                ),
              ],
            ),
        },
      ),
    );
  }
}
