import 'package:equatable/equatable.dart';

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

  @override
  List<Object?> get props => [label, value];
}

/// Performance of one posted reel.
class ReelInsight extends Equatable {
  final String caption;
  final String posted;
  final int views;
  final int likes;
  final int shares;

  /// Syncs that came from this reel — the metric that ties content to money.
  final int syncs;

  const ReelInsight({
    required this.caption,
    required this.posted,
    required this.views,
    required this.likes,
    required this.shares,
    required this.syncs,
  });

  @override
  List<Object?> get props => [caption, posted, views, likes, shares, syncs];
}

/// Shortens a count for a stat tile — 4820 reads as "4.8k". Shared so the
/// bloc's headline figures and the screen's inline counts agree.
String compactCount(int value) {
  if (value < 1000) return '$value';
  final k = value / 1000;
  return '${k.toStringAsFixed(k >= 100 ? 0 : 1)}k';
}
