import 'package:equatable/equatable.dart';

/// A category, as the server defines it.
///
/// [slug] is the key — it is what the write endpoints take, and what a stored
/// choice is keyed on. [name] is for display only. The app used to ship its own
/// copy of this list; it drifted from the server's by one duplicate entry,
/// which is why the catalogue is fetched now.
class InterestOption extends Equatable {
  const InterestOption({
    required this.slug,
    required this.name,
    this.group,
  });

  final String slug;
  final String name;
  final String? group;

  factory InterestOption.fromJson(Map<String, dynamic> json) => InterestOption(
        slug: json['slug'] as String,
        name: json['name'] as String,
        group: json['group'] as String?,
      );

  @override
  List<Object?> get props => [slug, name, group];
}
