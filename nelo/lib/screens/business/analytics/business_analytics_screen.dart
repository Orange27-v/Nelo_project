import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/business/business_bloc.dart';
import 'package:nelo/logic/blocs/business/business_event.dart';
import 'package:nelo/logic/blocs/business/business_state.dart';
import 'package:nelo/screens/business/widgets/business_app_bar_actions.dart';
import 'package:nelo/models/insights.dart';
import 'package:nelo/screens/headers/headers.dart';

/// BUSINESS insights.
///
/// Answers the four questions a merchant actually pays for: is my spend
/// working, are my reels working, who is syncing with me, and when.
///
/// The figures come from [BusinessBloc]; the reporting window is state, so
/// switching it reloads rather than just repainting.
///
/// Chart forms follow the data's job — magnitude reads as bar length in a
/// single brand hue (colour is not carrying the value), and the only
/// categorical palette on screen is the gender split, whose hues are the
/// validated slots 1-3. Every segment is directly labelled, which is also
/// the relief required for the aqua step's contrast on a light surface.
class BusinessAnalyticsScreen extends StatefulWidget {
  const BusinessAnalyticsScreen({super.key});

  @override
  State<BusinessAnalyticsScreen> createState() =>
      _BusinessAnalyticsScreenState();
}

class _BusinessAnalyticsScreenState extends State<BusinessAnalyticsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<BusinessBloc>().add(const BusinessProfileRequested());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.scaffoldBackgroundColor,
      child: Column(
        children: [
          const CustomAppBar(
            title: 'Insights',
            showBackButton: false,
            actions: [BusinessAppBarActions()],
          ),
          Expanded(
            child: BlocBuilder<BusinessBloc, BusinessState>(
              builder: (context, state) {
                if (state.isLoading || !state.hasLoaded) {
                  return const Center(child: CupertinoActivityIndicator());
                }

                if (!state.hasInsights) {
                  return const _NothingYet();
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    _PeriodFilter(
                      selected: state.period,
                      onSelect: (period) => context
                          .read<BusinessBloc>()
                          .add(InsightsPeriodChanged(period)),
                    ),
                    const SizedBox(height: 20),

                    // Four headline numbers. A stat tile, not a chart - there
                    // is no shape to see in a single value.
                    //
                    // Two plain rows rather than a GridView: an aspect-ratio
                    // grid derives tile height from whatever width it gets,
                    // which is how these came to be 74px tall for 75px of
                    // content.
                    for (var row = 0; row * 2 < state.overview.length; row++) ...[
                      if (row != 0) const SizedBox(height: 12),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var col = 0;
                                col < 2 && row * 2 + col < state.overview.length;
                                col++) ...[
                              if (col != 0) const SizedBox(width: 12),
                              Expanded(
                                child: _StatTile(
                                    metric: state.overview[row * 2 + col]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 26),

                    const _SectionLabel('Story performance'),
                    const SizedBox(height: 10),
                    _StorySummary(stories: state.stories),
                    const SizedBox(height: 12),
                    for (final story in state.stories) ...[
                      _StoryRow(story: story),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 16),

                    const _SectionLabel('Where your syncs come from'),
                    const SizedBox(height: 10),
                    _BarBreakdown(slices: state.syncsByLocation),
                    const SizedBox(height: 26),

                    const _SectionLabel('What they are interested in'),
                    const SizedBox(height: 10),
                    _BarBreakdown(slices: state.syncsByInterest),
                    const SizedBox(height: 26),

                    const _SectionLabel('When they sync'),
                    const SizedBox(height: 10),
                    _TimeOfDay(slices: state.syncsByTime),
                    const SizedBox(height: 26),

                    const _SectionLabel('Who they are'),
                    const SizedBox(height: 10),
                    _GenderSplit(slices: state.syncsByGender),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// --- chrome -------------------------------------------------------------

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text.toUpperCase(),
      style: theme.textTheme.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
      ),
    );
  }
}

/// One row of range controls above the charts.
class _PeriodFilter extends StatelessWidget {
  final InsightsPeriod selected;
  final ValueChanged<InsightsPeriod> onSelect;

  const _PeriodFilter({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        for (var i = 0; i < InsightsPeriod.values.length; i++) ...[
          if (i != 0) const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: () => onSelect(InsightsPeriod.values[i]),
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: InsightsPeriod.values[i] == selected
                      ? kPrimaryColor.withValues(alpha: 0.1)
                      : theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: InsightsPeriod.values[i] == selected
                        ? kPrimaryColor
                        : theme.colorScheme.outlineVariant,
                  ),
                ),
                child: Text(
                  InsightsPeriod.values[i].label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: InsightsPeriod.values[i] == selected
                        ? kPrimaryColor
                        : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final InsightMetric metric;
  const _StatTile({required this.metric});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final delta = metric.delta;
    final up = (delta ?? 0) >= 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            metric.label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 6),
          // Ink, not a series colour — the number is text. FittedBox so a
          // large text scale shrinks the figure rather than overflowing.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              metric.value,
              maxLines: 1,
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          if (delta != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                // Direction is an icon as well as a colour, never colour alone.
                Icon(
                  up ? CupertinoIcons.arrow_up_right : CupertinoIcons.arrow_down_right,
                  size: 12,
                  color: up ? kPrimaryColor : Colors.red,
                ),
                const SizedBox(width: 3),
                Text(
                  '${(delta.abs() * 100).round()}%',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: up ? kPrimaryColor : Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// --- stories ------------------------------------------------------------

class _StorySummary extends StatelessWidget {
  final List<StoryInsight> stories;
  const _StorySummary({required this.stories});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    int total(int Function(StoryInsight) pick) =>
        stories.fold(0, (sum, story) => sum + pick(story));

    final items = <(IconData, String, int)>[
      (CupertinoIcons.eye, 'Views', total((r) => r.views)),
      (CupertinoIcons.heart, 'Reactions', total((r) => r.reactions)),
      (CupertinoIcons.arrowshape_turn_up_right, 'Shares', total((r) => r.shares)),
      (CupertinoIcons.arrow_2_squarepath, 'Syncs', total((r) => r.syncs)),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            Expanded(
              child: Column(
                children: [
                  Icon(items[i].$1, size: 16, color: kPrimaryColor),
                  const SizedBox(height: 6),
                  Text(
                    compactCount(items[i].$3),
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    items[i].$2,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.45),
                    ),
                  ),
                ],
              ),
            ),
            if (i != items.length - 1)
              Container(
                width: 1,
                height: 30,
                color: theme.dividerColor.withValues(alpha: 0.5),
              ),
          ],
        ],
      ),
    );
  }
}

class _StoryRow extends StatelessWidget {
  final StoryInsight story;
  const _StoryRow({required this.story});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 56,
            decoration: BoxDecoration(
              color: kPrimaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(kDefaultBorderRadius),
            ),
            child: const Icon(CupertinoIcons.play_fill,
                color: kPrimaryColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // A story with no caption is ordinary — many are just the
                  // picture — so it is named by when it went out rather than
                  // left blank.
                  story.caption?.trim().isNotEmpty ?? false
                      ? story.caption!
                      : 'Untitled story',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  story.postedAt == null
                      ? 'Not published'
                      : DateFormat('d MMM, h:mm a').format(story.postedAt!),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    _MiniStat(
                        icon: CupertinoIcons.eye, value: compactCount(story.views)),
                    _MiniStat(
                        icon: CupertinoIcons.heart, value: compactCount(story.reactions)),
                    _MiniStat(
                        icon: CupertinoIcons.arrowshape_turn_up_right,
                        value: compactCount(story.shares)),
                    _MiniStat(
                        icon: CupertinoIcons.arrow_2_squarepath,
                        value: compactCount(story.syncs),
                        emphasise: true),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final bool emphasise;

  const _MiniStat({
    required this.icon,
    required this.value,
    this.emphasise = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = emphasise
        ? kPrimaryColor
        : theme.colorScheme.onSurface.withValues(alpha: 0.45);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
          Icon(icon, size: 12, color: tone),
          const SizedBox(width: 4),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11,
              fontWeight: emphasise ? FontWeight.bold : FontWeight.w500,
              color: emphasise
                  ? kPrimaryColor
                  : theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
      ],
    );
  }
}

// --- breakdowns ---------------------------------------------------------

/// Horizontal bars. Length carries the magnitude, so every bar is the same
/// hue — colour is not encoding anything here.
class _BarBreakdown extends StatelessWidget {
  final List<InsightSlice> slices;

  const _BarBreakdown({required this.slices});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final max = slices.map((s) => s.value).reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      ),
      child: Column(
        children: [
          for (final slice in slices)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          slice.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      // Direct label — no axis needed for five bars.
                      Text(
                        '${slice.value}',
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LayoutBuilder(
                    builder: (context, constraints) => Stack(
                      children: [
                        Container(
                          height: 8,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        Container(
                          height: 8,
                          width: constraints.maxWidth * (slice.value / max),
                          decoration: BoxDecoration(
                            color: kPrimaryColor,
                            // Rounded data-end, anchored to the baseline.
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Vertical bars over an ordered scale, so time reads left to right.
class _TimeOfDay extends StatelessWidget {
  final List<InsightSlice> slices;
  const _TimeOfDay({required this.slices});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final max = slices.map((s) => s.value).reduce((a, b) => a > b ? a : b);
    final peak = slices.firstWhere((s) => s.value == max);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Busiest around ${peak.label}',
            style: theme.textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 132,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < slices.length; i++) ...[
                  if (i != 0) const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        // Label only the peak, not every bar.
                        if (slices[i].value == max)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '${slices[i].value}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        // Flexes into whatever height is left after the
                        // peak label and the axis label. A hardcoded bar
                        // height plus both labels exceeded the box.
                        Expanded(
                          child: FractionallySizedBox(
                            alignment: Alignment.bottomCenter,
                            heightFactor: slices[i].value / max,
                            child: Container(
                              decoration: BoxDecoration(
                                color: slices[i].value == max
                                    ? kPrimaryColor
                                    : kPrimaryColor.withValues(alpha: 0.35),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          slices[i].label,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 10,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.45),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Part-of-whole across three categories — one split bar rather than a pie,
/// with a legend and a direct label on every segment.
class _GenderSplit extends StatelessWidget {
  final List<InsightSlice> slices;
  const _GenderSplit({required this.slices});

  /// Validated categorical slots 1–3 (see references/palette.md). Checked
  /// with scripts/validate_palette.js against both surfaces: all pass.
  static const _light = [Color(0xFF2A78D6), Color(0xFFEB6834), Color(0xFF1BAF7A)];
  static const _dark = [Color(0xFF3987E5), Color(0xFFD95926), Color(0xFF199E70)];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final palette = isDark ? _dark : _light;

    final total = slices.fold(0, (sum, s) => sum + s.value);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 2px surface gaps between segments keep adjacent fills separable.
          Row(
            children: [
              for (var i = 0; i < slices.length; i++) ...[
                if (i != 0) const SizedBox(width: 2),
                Expanded(
                  flex: slices[i].value,
                  child: Container(
                    height: 12,
                    decoration: BoxDecoration(
                      color: palette[i % palette.length],
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),

          // Legend + direct labels: identity is never colour alone, and the
          // visible values are the relief the contrast check requires.
          for (var i = 0; i < slices.length; i++)
            Padding(
              padding: EdgeInsets.only(
                  bottom: i == slices.length - 1 ? 0 : 10),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: palette[i % palette.length],
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      slices[i].label,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  Text(
                    '${slices[i].value}',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${(slices[i].value / total * 100).round()}%',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.45),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Nothing has happened yet.
///
/// Shown instead of a page of zeroed charts. A merchant who has posted nothing
/// and synced with nobody should read that plainly — axes at zero look like a
/// broken screen, and inventing figures to fill them would be worse.
class _NothingYet extends StatelessWidget {
  const _NothingYet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.chart_bar,
              size: 44,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.25),
            ),
            const SizedBox(height: 16),
            Text(
              'No activity in this window',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Post a story or sync with customers, and the numbers will '
              'appear here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
