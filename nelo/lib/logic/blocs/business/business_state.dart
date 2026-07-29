import 'package:equatable/equatable.dart';
import 'package:nelo/models/insights.dart';
import 'package:nelo/models/session.dart';

enum BusinessStatus { initial, loading, ready, failed }

class BusinessState extends Equatable {
  const BusinessState({
    this.status = BusinessStatus.initial,
    this.business,
    this.insights = BusinessInsights.empty,
    this.period = InsightsPeriod.month,
    this.isSubmitting = false,
    this.message,
  });

  final BusinessStatus status;

  /// The merchant's own profile, from the session. Null until first load.
  final SessionBusiness? business;

  /// Counted from tables on the server. Nothing here is generated locally.
  final BusinessInsights insights;

  final InsightsPeriod period;

  final bool isSubmitting;
  final String? message;

  String get businessName => business?.name ?? '';

  String get category => business?.category ?? '';

  String get location => business?.location ?? '';

  /// Read-only, always. Verification is granted by an administrator, never
  /// claimed by the app.
  bool get isVerified => business?.isVerified ?? false;

  String get verificationTier => business?.verificationTier ?? 'none';

  int get syncedCustomers => insights.syncs;

  int get reach => insights.reach;

  int? get acceptanceRate => insights.acceptanceRate;

  List<InsightMetric> get overview => insights.overview;

  List<StoryInsight> get stories => insights.stories;

  List<InsightSlice> get syncsByLocation => insights.byLocation;

  List<InsightSlice> get syncsByInterest => insights.byInterest;

  List<InsightSlice> get syncsByTime => insights.byHour;

  List<InsightSlice> get syncsByGender => insights.byGender;

  bool get isLoading => status == BusinessStatus.loading;

  bool get hasLoaded => status == BusinessStatus.ready;

  /// Whether there is anything worth charting yet. A merchant with no
  /// activity sees that plainly rather than a page of zeroed axes.
  bool get hasInsights => hasLoaded && !insights.isEmpty;

  BusinessState copyWith({
    BusinessStatus? status,
    SessionBusiness? business,
    BusinessInsights? insights,
    InsightsPeriod? period,
    bool? isSubmitting,
    String? message,
  }) =>
      BusinessState(
        status: status ?? this.status,
        business: business ?? this.business,
        insights: insights ?? this.insights,
        period: period ?? this.period,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        // Not carried: a stale message re-shown on the next state change
        // reads as a new failure.
        message: message,
      );

  @override
  List<Object?> get props =>
      [status, business, insights, period, isSubmitting, message];
}
