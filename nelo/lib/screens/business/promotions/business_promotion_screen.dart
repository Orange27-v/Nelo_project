import 'package:flutter/cupertino.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/business/widgets/business_app_bar_actions.dart';

/// BUSINESS content upload — create and promote a reel.
///
/// Rebuilt around what a merchant actually needs to decide: what they are
/// uploading, what it will say, how long it runs and what that costs. The
/// previous version was an empty drop box, two unlabelled radio rows and a
/// red snackbar when you missed one.
class BusinessPromotionScreen extends StatefulWidget {
  const BusinessPromotionScreen({super.key});

  @override
  State<BusinessPromotionScreen> createState() =>
      _BusinessPromotionScreenState();
}

/// A promotion length the merchant can buy.
class _DurationOption {
  final String id;
  final String title;
  final String description;
  final String price;
  final bool isPro;

  const _DurationOption({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    this.isPro = false,
  });
}

class _BusinessPromotionScreenState extends State<BusinessPromotionScreen> {
  static const _durations = [
    _DurationOption(
      id: '1h',
      title: '1 hour',
      description: 'Included on the free plan, one reel a month.',
      price: 'Free',
    ),
    _DurationOption(
      id: '24h',
      title: '24 hours',
      description: 'Stays in Discover all day and can be pinned to the top.',
      price: 'Pro',
      isPro: true,
    ),
  ];

  static const _maxCaption = 120;

  final _caption = TextEditingController();
  String? _selectedDuration;
  bool _hasVideo = false;

  @override
  void initState() {
    super.initState();
    _caption.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  bool get _canLaunch => _hasVideo && _selectedDuration != null;

  void _onLaunch() {
    final duration =
        _durations.firstWhere((d) => d.id == _selectedDuration).title;

    AppBottomSheet.show(
      context: context,
      child: _LaunchedSheet(duration: duration),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: CustomAppBar(
        title: 'Promote Content',
        showBackButton: true,
        onBackButtonPressed: () => Navigator.of(context).pop(),
        actions: const [BusinessAppBarActions()],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: [
                Text(
                  'Create a reel',
                  style: textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Short videos show up in Discover, so customers can find '
                  'you and sync in one tap.',
                  style: textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 24),

                _UploadZone(
                  hasVideo: _hasVideo,
                  onTap: () => setState(() => _hasVideo = true),
                  onRemove: () => setState(() => _hasVideo = false),
                ),
                const SizedBox(height: 24),

                const _SectionLabel('Caption'),
                const SizedBox(height: 10),
                _CaptionField(
                  controller: _caption,
                  maxLength: _maxCaption,
                ),
                const SizedBox(height: 24),

                const _SectionLabel('How long should it run'),
                const SizedBox(height: 10),
                _DurationPicker(
                  options: _durations,
                  selectedId: _selectedDuration,
                  onSelect: (id) => setState(() => _selectedDuration = id),
                ),
                const SizedBox(height: 20),

                const _ReachNote(),
                const SizedBox(height: 8),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Says what is missing instead of waiting for a tap and
                  // then scolding with a red snackbar.
                  if (!_canLaunch)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        !_hasVideo
                            ? 'Add a video to continue'
                            : 'Choose how long it runs',
                        style: textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.45),
                        ),
                      ),
                    ),
                  CustomButton.primary(
                    text: 'Launch promotion',
                    onPressed: _canLaunch ? _onLaunch : null,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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

/// Drop area before a video is picked; a summary row afterwards.
class _UploadZone extends StatelessWidget {
  final bool hasVideo;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _UploadZone({
    required this.hasVideo,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    if (hasVideo) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(kDefaultBorderRadius),
          border: Border.all(color: kPrimaryColor),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 72,
              decoration: BoxDecoration(
                color: kPrimaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(kDefaultBorderRadius),
              ),
              child: const Icon(CupertinoIcons.play_fill,
                  color: kPrimaryColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'promo_reel.mp4',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '0:28 · 12.4 MB',
                    style: textTheme.bodySmall?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: onRemove,
              child: Text(
                'Remove',
                style: textTheme.labelMedium?.copyWith(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 36),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(kDefaultBorderRadius),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: kPrimaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(CupertinoIcons.cloud_upload,
                  color: kPrimaryColor, size: 26),
            ),
            const SizedBox(height: 14),
            Text(
              'Tap to upload a video',
              style:
                  textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'MP4 or MOV · up to 60 seconds',
              style: textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CaptionField extends StatelessWidget {
  final TextEditingController controller;
  final int maxLength;

  const _CaptionField({required this.controller, required this.maxLength});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        TextField(
          controller: controller,
          maxLines: 3,
          maxLength: maxLength,
          decoration: InputDecoration(
            hintText: 'Say what the offer is, in a line or two.',
            counterText: '',
            hintStyle: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${controller.text.length}/$maxLength',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
          ),
        ),
      ],
    );
  }
}

/// Grouped radio rows, each stating what it costs and what it gets you.
class _DurationPicker extends StatelessWidget {
  final List<_DurationOption> options;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  const _DurationPicker({
    required this.options,
    required this.selectedId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            _DurationRow(
              option: options[i],
              isSelected: selectedId == options[i].id,
              onTap: () => onSelect(options[i].id),
            ),
            if (i != options.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                color: theme.dividerColor.withValues(alpha: 0.4),
              ),
          ],
        ],
      ),
    );
  }
}

class _DurationRow extends StatelessWidget {
  final _DurationOption option;
  final bool isSelected;
  final VoidCallback onTap;

  const _DurationRow({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return InkWell(
      onTap: onTap,
      child: Container(
        color: isSelected ? kPrimaryColor.withValues(alpha: 0.05) : null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isSelected
                  ? CupertinoIcons.largecircle_fill_circle
                  : CupertinoIcons.circle,
              size: 20,
              color: isSelected
                  ? kPrimaryColor
                  : theme.colorScheme.onSurface.withValues(alpha: 0.3),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        option.title,
                        style: textTheme.bodyLarge?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: option.isPro
                              ? kPrimaryColor.withValues(alpha: 0.12)
                              : theme.colorScheme.onSurface
                                  .withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          option.price.toUpperCase(),
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: option.isPro
                                ? kPrimaryColor
                                : theme.colorScheme.onSurface
                                    .withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    option.description,
                    style: textTheme.bodySmall?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the merchant gets for this, stated plainly.
class _ReachNote extends StatelessWidget {
  const _ReachNote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.55);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kPrimaryColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(CupertinoIcons.info_circle,
              size: 17, color: kPrimaryColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Customers who sync from your reel earn ₦25, and you only pay '
              'for the ones who sync you back.',
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _LaunchedSheet extends StatelessWidget {
  final String duration;

  const _LaunchedSheet({required this.duration});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: kPrimaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded,
                color: kPrimaryColor, size: 34),
          ),
          const SizedBox(height: 20),
          Text(
            'Your reel is live',
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'It will show in Discover for the next $duration. You can track '
            'views and syncs from Insights.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 24),
          CustomButton.primary(
            text: 'Done',
            onPressed: () {
              Navigator.of(context).pop(); // the sheet
              Navigator.of(context).pop(); // back to the dashboard
            },
          ),
        ],
      ),
    );
  }
}
