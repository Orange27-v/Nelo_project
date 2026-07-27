import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:nelo/logic/blocs/business/business_event.dart';
import 'package:nelo/logic/blocs/business/business_state.dart';
import 'package:nelo/models/insights.dart';

class BusinessBloc extends Bloc<BusinessEvent, BusinessState> {
  BusinessBloc() : super(const BusinessState()) {
    on<LoadBusinessProfile>(_onLoadBusinessProfile);
    on<UpdateBusinessCategory>(_onUpdateBusinessCategory);
    on<LoadBusinessInsights>(_onLoadInsights);
    on<InsightsPeriodChanged>(_onPeriodChanged);
  }

  void _onLoadBusinessProfile(
      LoadBusinessProfile event, Emitter<BusinessState> emit) {
    emit(state.copyWith(status: BusinessStatus.loading));
    emit(_withInsights(
      state.copyWith(
        status: BusinessStatus.loaded,
        businessName: 'Chinedu Global Ventures',
        category: 'Logistics',
        location: 'Enugu, Nigeria',
      ),
      state.period,
    ));
  }

  void _onUpdateBusinessCategory(
      UpdateBusinessCategory event, Emitter<BusinessState> emit) {
    emit(state.copyWith(category: event.category));
  }

  void _onLoadInsights(LoadBusinessInsights event, Emitter<BusinessState> emit) {
    emit(_withInsights(state, state.period));
  }

  void _onPeriodChanged(
      InsightsPeriodChanged event, Emitter<BusinessState> emit) {
    if (event.period == state.period) return;
    emit(_withInsights(state, event.period));
  }

  // --- figures ------------------------------------------------------------
  // Still generated locally, but they now live behind the bloc instead of
  // inside the screen, and they are scaled off a 30-day baseline so changing
  // the window genuinely changes the numbers. Replace the body of
  // [_withInsights] when the analytics endpoint lands.

  static BusinessState _withInsights(BusinessState base, InsightsPeriod period) {
    final factor = period.days / 30;
    int scale(int monthly) => (monthly * factor).round();

    final syncs = scale(340);
    final reach = scale(12400);

    return base.copyWith(
      period: period,
      syncedCustomers: syncs,
      acceptanceRate: 0.72,
      reach: reach,
      overview: [
        InsightMetric(label: 'Reach', value: compactCount(reach), delta: 0.12),
        InsightMetric(label: 'Syncs', value: '$syncs', delta: 0.15),
        const InsightMetric(label: 'Accepted', value: '72%', delta: 0.04),
        InsightMetric(
          label: 'Spent',
          value: _naira.format(syncs * 36),
          delta: -0.02,
        ),
      ],
      reels: [
        ReelInsight(
          caption: 'New Summer Collection is here!',
          posted: '2 days ago',
          views: scale(4820),
          likes: scale(612),
          shares: scale(88),
          syncs: scale(143),
        ),
        ReelInsight(
          caption: 'Limited edition drops every Friday',
          posted: '5 days ago',
          views: scale(3110),
          likes: scale(402),
          shares: scale(51),
          syncs: scale(96),
        ),
        ReelInsight(
          caption: 'Shop now. Thank you Lagos!',
          posted: '1 week ago',
          views: scale(1740),
          likes: scale(188),
          shares: scale(22),
          syncs: scale(41),
        ),
      ],
      syncsByLocation: [
        InsightSlice(label: 'Lagos Island', value: scale(128)),
        InsightSlice(label: 'Ikeja', value: scale(94)),
        InsightSlice(label: 'Lekki', value: scale(61)),
        InsightSlice(label: 'Surulere', value: scale(38)),
        InsightSlice(label: 'Yaba', value: scale(19)),
      ],
      syncsByInterest: [
        InsightSlice(label: 'Fashion & Apparel', value: scale(141)),
        InsightSlice(label: 'Shoes', value: scale(82)),
        InsightSlice(label: 'Accessories', value: scale(66)),
        InsightSlice(label: 'Jewelry', value: scale(31)),
        InsightSlice(label: 'Cosmetics', value: scale(20)),
      ],
      // Ordered scale — hours of the day, so it reads left to right.
      syncsByTime: [
        InsightSlice(label: '6a', value: scale(12)),
        InsightSlice(label: '9a', value: scale(34)),
        InsightSlice(label: '12p', value: scale(58)),
        InsightSlice(label: '3p', value: scale(47)),
        InsightSlice(label: '6p', value: scale(89)),
        InsightSlice(label: '9p', value: scale(71)),
        InsightSlice(label: '12a', value: scale(29)),
      ],
      syncsByGender: [
        InsightSlice(label: 'Female', value: scale(196)),
        InsightSlice(label: 'Male', value: scale(128)),
        InsightSlice(label: 'Undisclosed', value: scale(16)),
      ],
    );
  }

  static final _naira = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
}
