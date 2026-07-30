import 'package:nelo/screens/business/settings/business_settings_screen.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/widgets/shared_app_bar_actions.dart';

/// Settings + notification bell for every business header.
///
/// [SharedAppBarActions] takes the settings destination from its caller so
/// the two roles can differ; this pins the business one in a single place so
/// the tabs, the promote flow and the header all agree.
class BusinessAppBarActions extends StatelessWidget {
  /// The settings screen itself sets this false — a settings icon that opens
  /// the screen you are already on is a dead end.
  final bool showSettings;

  const BusinessAppBarActions({super.key, this.showSettings = true});

  @override
  Widget build(BuildContext context) {
    return SharedAppBarActions(
      showSettings: showSettings,
      accent: kBusinessAccent,
      isBusiness: true,
      onSettingsTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const BusinessSettingsScreen()),
      ),
    );
  }
}
