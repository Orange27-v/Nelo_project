import 'package:equatable/equatable.dart';

class UserState extends Equatable {
  final bool allowSyncing;
  final bool pauseEarnings;

  // --- profile ---
  final String name;
  final String phone;
  final String location;
  final List<String> interests;

  /// When the earning terms were accepted. Null until they are.
  final DateTime? consentAcceptedAt;

  // --- activity, shown on the profile ---
  final int totalSyncs;
  final double totalEarned;
  final int pendingSyncs;

  const UserState({
    this.allowSyncing = true,
    this.pauseEarnings = false,
    this.name = 'John Doe',
    this.phone = '+234 800 000 0000',
    this.location = '',
    this.interests = const [],
    this.consentAcceptedAt,
    this.totalSyncs = 0,
    this.totalEarned = 0,
    this.pendingSyncs = 0,
  });

  /// "Fashion & Apparel, Shoes +2" — sized for a settings row value.
  String get interestSummary {
    if (interests.isEmpty) return '';
    if (interests.length <= 2) return interests.join(', ');
    return '${interests.take(2).join(', ')} +${interests.length - 2}';
  }

  @override
  List<Object?> get props => [
        allowSyncing,
        pauseEarnings,
        name,
        phone,
        location,
        interests,
        consentAcceptedAt,
        totalSyncs,
        totalEarned,
        pendingSyncs,
      ];

  UserState copyWith({
    bool? allowSyncing,
    bool? pauseEarnings,
    String? name,
    String? phone,
    String? location,
    List<String>? interests,
    DateTime? consentAcceptedAt,
    int? totalSyncs,
    double? totalEarned,
    int? pendingSyncs,
  }) {
    return UserState(
      allowSyncing: allowSyncing ?? this.allowSyncing,
      pauseEarnings: pauseEarnings ?? this.pauseEarnings,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      interests: interests ?? this.interests,
      consentAcceptedAt: consentAcceptedAt ?? this.consentAcceptedAt,
      totalSyncs: totalSyncs ?? this.totalSyncs,
      totalEarned: totalEarned ?? this.totalEarned,
      pendingSyncs: pendingSyncs ?? this.pendingSyncs,
    );
  }
}
