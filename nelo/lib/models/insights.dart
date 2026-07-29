import 'package:equatable/equatable.dart';
import 'package:nelo/models/money.dart';

/// Reporting window the insights screen is showing.
enum InsightsPeriod {
  week('7 days', 7),
  month('30 days', 30),
  quarter('90 days', 90);

  const InsightsPeriod(this.label, this.days);

  final String label;
  final int days;
}

/// A single headline figure — rendered as a stat tile, not a chart.
class InsightMetric extends Equatable {
  final String label;
  final String value;

  /// Change against the previous window. Null when there is nothing to
  /// compare against, so the tile shows no arrow at all.
  final double? delta;

  const InsightMetric({required this.label, required this.value, this.delta});

  @override
  List<Object?> get props => [label, value, delta];
}

/// One labelled magnitude in a breakdown (location, interest, hour, gender).
class InsightSlice extends Equatable {
  final String label;
  final int value;

  const InsightSlice({required this.label, required this.value});

  factory InsightSlice.fromJson(Map<String, dynamic> json) => InsightSlice(
        label: json['label'] as String? ?? '',
        value: json['value'] as int? ?? 0,
      );

  @override
  List<Object?> get props => [label, value];
}

/// Performance of one posted story.
///
/// [syncs] is the number that ties content to money: requests whose source was
/// this story. It is only ever as good as the attribution the app sends, so a
/// story nobody opened from reads zero rather than a share of the total —
/// which is the honest answer, and the one that tells a merchant their story
/// is not converting.
class StoryInsight extends Equatable {
  const StoryInsight({
    required this.id,
    required this.views,
    required this.reactions,
    required this.shares,
    required this.syncs,
    this.caption,
    this.postedAt,
  });

  final int id;
  final String? caption;
  final DateTime? postedAt;

  final int views;
  final int reactions;
  final int shares;
  final int syncs;

  factory StoryInsight.fromJson(Map<String, dynamic> json) => StoryInsight(
        id: json['id'] as int,
        caption: json['caption'] as String?,
        postedAt: json['posted_at'] == null
            ? null
            : DateTime.tryParse(json['posted_at'].toString()),
        views: json['views'] as int? ?? 0,
        reactions: json['reactions'] as int? ?? 0,
        shares: json['shares'] as int? ?? 0,
        syncs: json['syncs'] as int? ?? 0,
      );

  @override
  List<Object?> get props => [id, views, reactions, shares, syncs];
}

/// Everything the insights screen shows, for one window.
///
/// Every figure is counted from a table on the server. This screen used to
/// generate its own numbers, and a merchant deciding what to spend on the
/// strength of invented figures is the worst possible use of a made-up number.
class BusinessInsights extends Equatable {
  const BusinessInsights({
    required this.periodDays,
    required this.reach,
    required this.syncs,
    required this.spent,
    required this.stories,
    required this.byLocation,
    required this.byInterest,
    required this.byHour,
    required this.byGender,
    this.reachDelta,
    this.syncsDelta,
    this.acceptanceRate,
  });

  final int periodDays;

  final int reach;
  final int syncs;
  final Money spent;

  /// Change against the window before, or null when there is nothing to
  /// compare against. Zero to five is a first week, not "+500%", and an arrow
  /// implies a trend somebody could act on.
  final double? reachDelta;
  final double? syncsDelta;

  /// Null before anything has been answered.
  final int? acceptanceRate;

  final List<StoryInsight> stories;
  final List<InsightSlice> byLocation;
  final List<InsightSlice> byInterest;
  final List<InsightSlice> byHour;
  final List<InsightSlice> byGender;

  /// The four headline tiles, ready to render.
  List<InsightMetric> get overview => [
        InsightMetric(
          label: 'Reach',
          value: compactCount(reach),
          delta: reachDelta,
        ),
        InsightMetric(label: 'Syncs', value: '$syncs', delta: syncsDelta),
        InsightMetric(
          label: 'Accepted',
          value: acceptanceRate == null ? '—' : '$acceptanceRate%',
        ),
        InsightMetric(label: 'Spent', value: spent.formatGrouped()),
      ];

  bool get isEmpty => reach == 0 && syncs == 0 && stories.isEmpty;

  factory BusinessInsights.fromJson(Map<String, dynamic> json) {
    final overview =
        (json['overview'] as Map?)?.cast<String, dynamic>() ?? const {};

    List<InsightSlice> slices(String key) =>
        (json[key] as List?)
            ?.map((item) =>
                InsightSlice.fromJson((item as Map).cast<String, dynamic>()))
            .toList(growable: false) ??
        const [];

    return BusinessInsights(
      periodDays: json['period_days'] as int? ?? 30,
      reach: overview['reach'] as int? ?? 0,
      // `num`, not `double`: JSON renders 1.0 as 1, and casting straight to
      // double would throw on exactly the values that mean "doubled".
      reachDelta: (overview['reach_delta'] as num?)?.toDouble(),
      syncs: overview['syncs'] as int? ?? 0,
      syncsDelta: (overview['syncs_delta'] as num?)?.toDouble(),
      acceptanceRate: overview['acceptance_rate'] as int?,
      spent: Money.fromKobo(overview['spent_kobo'] as int? ?? 0),
      stories: (json['stories'] as List?)
              ?.map((item) =>
                  StoryInsight.fromJson((item as Map).cast<String, dynamic>()))
              .toList(growable: false) ??
          const [],
      byLocation: slices('syncs_by_location'),
      byInterest: slices('syncs_by_interest'),
      byHour: slices('syncs_by_hour'),
      byGender: slices('syncs_by_gender'),
    );
  }

  static const empty = BusinessInsights(
    periodDays: 30,
    reach: 0,
    syncs: 0,
    spent: Money.zero,
    stories: [],
    byLocation: [],
    byInterest: [],
    byHour: [],
    byGender: [],
  );

  @override
  List<Object?> get props => [
        periodDays,
        reach,
        syncs,
        spent,
        acceptanceRate,
        stories,
        byLocation,
        byInterest,
        byHour,
        byGender,
      ];
}

/// Shortens a count for a stat tile — 4820 reads as "4.8k". Shared so the
/// bloc's headline figures and the screen's inline counts agree.
String compactCount(int value) {
  if (value < 1000) return '$value';
  final k = value / 1000;
  return '${k.toStringAsFixed(k >= 100 ? 0 : 1)}k';
}
