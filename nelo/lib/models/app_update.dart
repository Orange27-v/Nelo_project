import 'package:equatable/equatable.dart';

/// What this build is allowed to do.
enum UpdateRequirement {
  /// Current enough. Nothing is shown.
  none,

  /// Behind, but usable. A card that can be dismissed.
  optional,

  /// Too old to run. A gate that cannot be.
  required,
}

/// The server's answer about which builds may still run.
///
/// The comparison lives here rather than in a widget so it can be tested on its
/// own — the boundaries are the part worth being sure about, and getting
/// `build == minBuild` wrong locks out the very build that was just shipped.
class AppUpdate extends Equatable {
  const AppUpdate({
    this.minBuild = 0,
    this.latestBuild,
    this.latestVersion,
    this.storeUrl,
    this.title,
    this.message,
  });

  /// Nothing is blocked and nothing is suggested. Also what a failed check
  /// falls back to — see [AppUpdate.unknown].
  static const none = AppUpdate();

  /// The answer when the server could not be asked.
  ///
  /// Deliberately identical to "you are fine". A gate that closed because a
  /// request failed would turn a brief outage into every install on the
  /// network blocking itself at once, and the people who could fix it would be
  /// behind the same gate.
  static const unknown = AppUpdate();

  /// The oldest build still allowed to run. Zero blocks nobody.
  final int minBuild;

  /// The newest build there is. Below it is a suggestion, not an order.
  final int? latestBuild;

  /// For somebody to read — "1.4.0". Never compared.
  final String? latestVersion;

  /// Where the update is, or null when there is nowhere to send anybody. That
  /// is the iOS case until there is an Apple Developer account.
  final String? storeUrl;

  final String? title;
  final String? message;

  /// Which band [build] falls in.
  ///
  /// `build == minBuild` is explicitly allowed: the floor is the oldest build
  /// that still works, not the oldest that does not.
  UpdateRequirement requirementFor(int build) {
    if (build < minBuild) return UpdateRequirement.required;

    final latest = latestBuild;

    if (latest != null && build < latest) return UpdateRequirement.optional;

    return UpdateRequirement.none;
  }

  /// Whether [storeUrl] is somewhere an app can honestly come from.
  ///
  /// The server validates this on write. Checked again here because the thing
  /// being protected is a tap on a screen somebody cannot leave, and one lock
  /// on a door that opens onto that is not enough.
  bool get hasStoreLink => isStoreUrl(storeUrl);

  static const _storeHosts = ['play.google.com', 'apps.apple.com'];
  static const _storeSchemes = ['market', 'itms-apps'];

  static bool isStoreUrl(String? url) {
    if (url == null || url.isEmpty) return false;

    final uri = Uri.tryParse(url);

    if (uri == null) return false;

    if (_storeSchemes.contains(uri.scheme)) return true;

    // HTTPS only: a plain-HTTP store link is a downgrade waiting to be
    // intercepted on exactly the networks this app runs on.
    return uri.scheme == 'https' && _storeHosts.contains(uri.host);
  }

  factory AppUpdate.fromJson(Map<String, dynamic> json) => AppUpdate(
        minBuild: json['min_build'] as int? ?? 0,
        latestBuild: json['latest_build'] as int?,
        latestVersion: json['latest_version'] as String?,
        storeUrl: json['store_url'] as String?,
        title: json['title'] as String?,
        message: json['message'] as String?,
      );

  @override
  List<Object?> get props =>
      [minBuild, latestBuild, latestVersion, storeUrl, title, message];
}
