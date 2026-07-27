import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/onboarding/shared/searchable_select_screen.dart';
import 'package:nelo/services/nigeria_location_service.dart';

/// Step 2 of 2 for location: pick an LGA within the chosen state.
///
/// Identical layout to [StateSelectScreen] — only the data and copy differ.
/// Back returns to the state step so the choice can be changed.
class LgaSelectScreen extends StatefulWidget {
  /// The state chosen on the previous screen.
  final String stateId;
  final String stateName;

  final String subtitle;
  final Color accent;
  final int step;
  final int totalSteps;
  final VoidCallback onBack;
  final void Function(String lgaId, String lgaName) onSubmit;
  final String? initialSelectedId;

  const LgaSelectScreen({
    super.key,
    required this.stateId,
    required this.stateName,
    required this.subtitle,
    required this.accent,
    required this.step,
    required this.totalSteps,
    required this.onBack,
    required this.onSubmit,
    this.initialSelectedId,
  });

  @override
  State<LgaSelectScreen> createState() => _LgaSelectScreenState();
}

class _LgaSelectScreenState extends State<LgaSelectScreen> {
  List<SelectOption>? _lgas;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lgas = await NigeriaLocationService.instance.getLgas(widget.stateId);
    if (!mounted) return;
    setState(() => _lgas = lgas);
  }

  @override
  Widget build(BuildContext context) {
    return SearchableSelectScreen(
      title: 'Select your local government',
      subtitle: widget.subtitle,
      searchHint: 'Search local government',
      emptyMessage: 'No local government found for ${widget.stateName}.',
      options: _lgas,
      accent: widget.accent,
      step: widget.step,
      totalSteps: widget.totalSteps,
      onBack: widget.onBack,
      initialSelectedId: widget.initialSelectedId,
      onSubmit: (option) => widget.onSubmit(option.id, option.name),
    );
  }
}
