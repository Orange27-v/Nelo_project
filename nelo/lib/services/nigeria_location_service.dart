import 'package:nelo/screens/onboarding/shared/searchable_select_screen.dart';
import 'package:nigeria_lg_state_city/nigeria_lg_state_city_method_channel.dart';

/// Reads Nigerian states and LGAs out of the bundled dataset.
///
/// Wraps the package's raw `List<dynamic>` API in typed [SelectOption]s so the
/// selection screens never touch untyped maps. Results are cached per session;
/// nothing is written to disk.
class NigeriaLocationService {
  NigeriaLocationService._();

  static final NigeriaLocationService instance = NigeriaLocationService._();

  final _platform = NigeriaLgStateCityMethodChannel();

  List<SelectOption>? _statesCache;
  final Map<String, List<SelectOption>> _lgaCache = {};

  /// All 36 states plus the FCT, sorted alphabetically.
  Future<List<SelectOption>> getStates() async {
    final cached = _statesCache;
    if (cached != null) return cached;

    final raw = await _platform.getStates();
    final states = raw
        .map((item) => SelectOption(
              id: item['id'].toString(),
              name: (item['name'] ?? '').toString(),
            ))
        .where((option) => option.name.isNotEmpty)
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    _statesCache = states;
    return states;
  }

  /// LGAs belonging to [stateId], sorted alphabetically.
  ///
  /// Note the dataset stores a state's own `id` as an int but an LGA's
  /// `stateId` as a string, so [stateId] must be the stringified value.
  Future<List<SelectOption>> getLgas(String stateId) async {
    final cached = _lgaCache[stateId];
    if (cached != null) return cached;

    final raw = await _platform.getLGAs(stateId);
    final lgas = raw
        .map((item) => SelectOption(
              id: item['id'].toString(),
              name: (item['name'] ?? '').toString(),
            ))
        .where((option) => option.name.isNotEmpty)
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    _lgaCache[stateId] = lgas;
    return lgas;
  }
}
