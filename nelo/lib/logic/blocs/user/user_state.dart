import 'package:equatable/equatable.dart';
import 'package:nelo/models/customer_profile.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/models/session.dart';

enum UserStatus { initial, loading, ready, failed }

class UserState extends Equatable {
  const UserState({
    this.status = UserStatus.initial,
    this.user,
    this.profile = CustomerProfile.empty,
    this.isSubmitting = false,
    this.message,
    this.isDeleted = false,
  });

  final UserStatus status;

  /// The account itself, from the session. Null until the first load.
  final SessionUser? user;

  /// Activity totals, consent and disclosures — the server's figures.
  final CustomerProfile profile;

  final bool isSubmitting;
  final String? message;

  /// The account has been erased and the app has to leave.
  final bool isDeleted;

  String get name => user?.name ?? '';

  String get phone => user?.phone ?? '';

  String get location =>
      [user?.lga, user?.state].whereType<String>().join(', ');

  List<String> get interests => user?.interests ?? const [];

  bool get allowSyncing => user?.allowSyncing ?? true;

  bool get pauseEarnings => user?.pauseEarnings ?? false;

  Money get totalEarned => profile.totalEarned;

  int get totalSyncs => profile.totalSyncs;

  int get pendingSyncs => profile.pendingSyncs;

  /// Whether the terms have moved since this person accepted them. The app
  /// re-prompts on the server's answer rather than on a shipped constant.
  bool get needsReconsent =>
      profile.consent != null && !profile.consent!.isCurrent;

  bool get isLoading => status == UserStatus.loading;

  bool get hasLoaded => status == UserStatus.ready;

  /// "Fashion & Apparel, Shoes +2" — sized for a settings row value.
  String get interestSummary {
    final list = interests;

    if (list.isEmpty) return '';
    if (list.length <= 2) return list.join(', ');

    return '${list.take(2).join(', ')} +${list.length - 2}';
  }

  UserState copyWith({
    UserStatus? status,
    SessionUser? user,
    CustomerProfile? profile,
    bool? isSubmitting,
    String? message,
    bool? isDeleted,
  }) =>
      UserState(
        status: status ?? this.status,
        user: user ?? this.user,
        profile: profile ?? this.profile,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        // Not carried forward: a stale message re-shown on the next state
        // change reads as a new failure.
        message: message,
        isDeleted: isDeleted ?? this.isDeleted,
      );

  @override
  List<Object?> get props =>
      [status, user, profile, isSubmitting, message, isDeleted];
}
