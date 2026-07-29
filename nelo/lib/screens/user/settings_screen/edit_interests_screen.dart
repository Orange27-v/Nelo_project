import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/onboarding_repository.dart';
import 'package:nelo/logic/blocs/user/user_bloc.dart';
import 'package:nelo/models/interest_option.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/onboarding/shared/interest_selection_view.dart';

/// Change the categories a customer will hear from.
///
/// This is the consent boundary, not a feed preference: only businesses whose
/// audience includes one of these may ask to sync. Removing a category is
/// therefore a withdrawal of reach, and the server replaces the set rather
/// than merging it so that removal actually removes.
///
/// The catalogue is fetched. The app used to ship its own copy of 211 rows
/// which had already drifted from the server's by a duplicate entry, and a
/// stale category here means a business that can no longer be found.
class EditInterestsScreen extends StatefulWidget {
  const EditInterestsScreen({super.key});

  @override
  State<EditInterestsScreen> createState() => _EditInterestsScreenState();
}

class _EditInterestsScreenState extends State<EditInterestsScreen> {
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
        // The session carries display names; the API writes slugs. Resolve
        // once the catalogue is in hand rather than guessing at a slug format.
        _selected = _resolve(options);
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  List<String> _resolve(List<InterestOption> options) {
    final names = context.read<UserBloc>().state.interests.toSet();

    return options
        .where((option) => names.contains(option.name))
        .map((option) => option.slug)
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final catalogue = _catalogue;

    return BlocConsumer<UserBloc, UserState>(
      listenWhen: (previous, current) =>
          previous.isSubmitting && !current.isSubmitting,
      listener: (context, state) {
        if (state.message == null) Navigator.of(context).pop();
      },
      builder: (context, state) => Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: CustomAppBar(
          title: 'Interests',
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
                    'Only businesses in these categories can ask to sync with '
                    'you. Removing one stops them reaching you.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ),
                Expanded(
                  child: InterestSelectionView(
                    options: options,
                    initialSelection: _selected,
                    accent: kPrimaryColor,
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
                      // At least one, or the account can be reached by nobody
                      // and earns nothing — which is what "allow syncing" off
                      // is for, said plainly, rather than a side effect of an
                      // empty list.
                      onPressed: _selected.isEmpty || state.isSubmitting
                          ? null
                          : () => context
                              .read<UserBloc>()
                              .add(UserInterestsSubmitted(_selected)),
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
