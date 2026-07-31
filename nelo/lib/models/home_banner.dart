import 'package:equatable/equatable.dart';
import 'package:nelo/config/environment.dart';

/// One slide in the home-screen carousel.
///
/// Named HomeBanner rather than Banner because Flutter's material library
/// already exports a Banner widget, and a model that shadows it makes every
/// import in this app a decision.
class HomeBanner extends Equatable {
  const HomeBanner({
    required this.id,
    required this.title,
    required this.imagePath,
    this.linkUrl,
  });

  final int id;

  /// For the back office. Never drawn — the artwork carries its own words.
  final String title;

  /// Rooted at the API host, e.g. "/storage/banners/spring.jpg".
  final String imagePath;

  /// Where a tap goes, or null when the slide is an announcement rather than
  /// an invitation.
  final String? linkUrl;

  bool get isTappable => linkUrl != null && linkUrl!.isNotEmpty;

  /// The address the image loader is given.
  ///
  /// The server sends a path rather than a URL, because it does not know which
  /// host the device reached it on — 10.0.2.2 from an emulator, a LAN address
  /// from a handset, a domain in production. An absolute path is joined onto
  /// that origin; an absolute URL is passed through untouched, so a future
  /// move to a CDN needs no change here.
  String get imageUrl => imagePath.startsWith('http')
      ? imagePath
      : '${Environment.assetBaseUrl}$imagePath';

  factory HomeBanner.fromJson(Map<String, dynamic> json) => HomeBanner(
        id: json['id'] as int,
        title: json['title'] as String? ?? '',
        imagePath: json['image_path'] as String? ?? '',
        linkUrl: json['link_url'] as String?,
      );

  @override
  List<Object?> get props => [id, title, imagePath, linkUrl];
}
