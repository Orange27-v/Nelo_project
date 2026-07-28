import 'package:equatable/equatable.dart';

/// A business as a customer sees it before any connection exists.
///
/// There is no phone number here, and there must never be one: a merchant's
/// number is released at mutual acceptance, exactly as the customer's is. The
/// asymmetry people expect — that a business is public and a customer is
/// private — is not one this product makes, because the number is what is
/// being traded in both directions.
class BusinessCard extends Equatable {
  const BusinessCard({
    required this.id,
    required this.name,
    required this.category,
    this.tagline,
    this.description,
    this.city,
    this.state,
    this.isVerified = false,
    this.verificationTier = 'none',
    this.categories = const [],
  });

  final int id;
  final String name;
  final String category;
  final String? tagline;
  final String? description;
  final String? city;
  final String? state;
  final bool isVerified;
  final String verificationTier;
  final List<String> categories;

  factory BusinessCard.fromJson(Map<String, dynamic> json) => BusinessCard(
        id: json['id'] as int,
        name: json['name'] as String,
        category: json['category'] as String? ?? '',
        tagline: json['tagline'] as String?,
        description: json['description'] as String?,
        city: json['city'] as String?,
        state: json['state'] as String?,
        isVerified: json['is_verified'] as bool? ?? false,
        verificationTier: json['verification_tier'] as String? ?? 'none',
        categories: (json['categories'] as List?)
                ?.map((c) => c.toString())
                .toList(growable: false) ??
            const [],
      );

  String get location => [city, state].whereType<String>().join(', ');

  @override
  List<Object?> get props => [id, name, category, isVerified];

  /// The untyped shape [SyncCard] still reads.
  ///
  /// A bridge, not a design: the card is shared with the syncs screens, which
  /// Phase 5 converts to models. Keeping the conversion here means there is
  /// one place to delete when it does, rather than a `['name']` in every
  /// screen that renders a card.
  Map<String, dynamic> toCardData() => {
        'id': id,
        'name': name,
        'category': category,
        'location': location,
        'isVerified': isVerified,
        if (tagline != null) 'tagline': tagline,
        if (description != null) 'info': description,
      };

}