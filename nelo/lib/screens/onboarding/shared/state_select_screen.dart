import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/onboarding/shared/searchable_select_screen.dart';
import 'package:nelo/services/nigeria_location_service.dart';

/// Step 1 of 2 for location: pick a state.
///
/// On Continue the caller advances to [LgaSelectScreen], which is the same
/// screen bound to the LGAs of whatever was chosen here.
class StateSelectScreen extends StatefulWidget {
  final String title;
  final String subtitle;
  final Color accent;
  final int step;
  final int totalSteps;
  final VoidCallback onBack;

  /// Receives both the id (needed to look up LGAs) and the display name.
  final void Function(String stateId, String stateName) onSubmit;

  final String? initialSelectedId;

  const StateSelectScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.step,
    required this.totalSteps,
    required this.onBack,
    required this.onSubmit,
    this.initialSelectedId,
  });

  @override
  State<StateSelectScreen> createState() => _StateSelectScreenState();
}

class _StateSelectScreenState extends State<StateSelectScreen> {
  List<SelectOption>? _states;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final states = await NigeriaLocationService.instance.getStates();
    if (!mounted) return;
    setState(() => _states = states);
  }

  @override
  Widget build(BuildContext context) {
    return SearchableSelectScreen(
      title: widget.title,
      subtitle: widget.subtitle,
      searchHint: 'Search state',
      emptyMessage: 'No state matches that search.',
      options: _states,
      accent: widget.accent,
      step: widget.step,
      totalSteps: widget.totalSteps,
      onBack: widget.onBack,
      initialSelectedId: widget.initialSelectedId,
      onSubmit: (option) => widget.onSubmit(option.id, option.name),
    );
  }
}
