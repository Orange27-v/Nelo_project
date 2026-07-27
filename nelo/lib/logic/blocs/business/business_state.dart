import 'package:equatable/equatable.dart';
import 'package:nelo/models/insights.dart';

enum BusinessStatus { initial, loading, loaded, error }

class BusinessState extends Equatable {
  final BusinessStatus status;

  // --- profile ---
  final String businessName;
  final String category;
  final String location;
  final String workingHours;
  final bool isVerified;

  // --- headline figures, also shown on the profile ---
  final int syncedCustomers;
  final double acceptanceRate;
  final int reach;

  // --- insights ---
  final InsightsPeriod period;
  final List<InsightMetric> overview;
  final List<ReelInsight> reels;
  final List<InsightSlice> syncsByLocation;
  final List<InsightSlice> syncsByInterest;
  final List<InsightSlice> syncsByTime;
  final List<InsightSlice> syncsByGender;

  const BusinessState({
    this.status = BusinessStatus.initial,
    this.businessName = 'Nelo Business',
    this.category = 'Retail',
    this.location = 'Lagos, Nigeria',
    this.workingHours = '9:00 AM - 5:00 PM',
    this.isVerified = true,
    this.syncedCustomers = 0,
    this.acceptanceRate = 0,
    this.reach = 0,
    this.period = InsightsPeriod.month,
    this.overview = const [],
    this.reels = const [],
    this.syncsByLocation = const [],
    this.syncsByInterest = const [],
    this.syncsByTime = const [],
    this.syncsByGender = const [],
  });

  bool get hasInsights => overview.isNotEmpty;

  @override
  List<Object?> get props => [
        status,
        businessName,
        category,
        location,
        workingHours,
        isVerified,
        syncedCustomers,
        acceptanceRate,
        reach,
        period,
        overview,
        reels,
        syncsByLocation,
        syncsByInterest,
        syncsByTime,
        syncsByGender,
      ];

  BusinessState copyWith({
    BusinessStatus? status,
    String? businessName,
    String? category,
    String? location,
    String? workingHours,
    bool? isVerified,
    int? syncedCustomers,
    double? acceptanceRate,
    int? reach,
    InsightsPeriod? period,
    List<InsightMetric>? overview,
    List<ReelInsight>? reels,
    List<InsightSlice>? syncsByLocation,
    List<InsightSlice>? syncsByInterest,
    List<InsightSlice>? syncsByTime,
    List<InsightSlice>? syncsByGender,
  }) {
    return BusinessState(
      status: status ?? this.status,
      businessName: businessName ?? this.businessName,
      category: category ?? this.category,
      location: location ?? this.location,
      workingHours: workingHours ?? this.workingHours,
      isVerified: isVerified ?? this.isVerified,
      syncedCustomers: syncedCustomers ?? this.syncedCustomers,
      acceptanceRate: acceptanceRate ?? this.acceptanceRate,
      reach: reach ?? this.reach,
      period: period ?? this.period,
      overview: overview ?? this.overview,
      reels: reels ?? this.reels,
      syncsByLocation: syncsByLocation ?? this.syncsByLocation,
      syncsByInterest: syncsByInterest ?? this.syncsByInterest,
      syncsByTime: syncsByTime ?? this.syncsByTime,
      syncsByGender: syncsByGender ?? this.syncsByGender,
    );
  }
}
