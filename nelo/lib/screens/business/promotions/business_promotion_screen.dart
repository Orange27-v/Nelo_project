import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:nelo/logic/blocs/business/stories_bloc.dart';
import 'package:nelo/screens/business/widgets/business_app_bar_actions.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:video_player/video_player.dart';

/// BUSINESS content upload — post a story.
///
/// The upload is real: a video goes straight to Bunny over resumable TUS, an
/// image is proxied through our own server. Neither is live when the upload
/// finishes — video has to encode, and both wait for moderation — and this
/// screen says so rather than implying a story is running the moment the
/// progress bar fills.
class BusinessPromotionScreen extends StatefulWidget {
  const BusinessPromotionScreen({super.key});

  @override
  State<BusinessPromotionScreen> createState() =>
      _BusinessPromotionScreenState();
}

/// A story length the merchant can post.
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
  /// The ids are the server's plan tiers, which is what decides how long the
  /// story actually lives — the titles here are only how it is described.
  static const _durations = [
    _DurationOption(
      id: 'free',
      title: '1 hour',
      description: 'Included on the free plan.',
      price: 'Free',
    ),
    _DurationOption(
      id: 'pro',
      title: '24 hours',
      description: 'Stays in Discover all day and can be pinned to the top.',
      price: 'Pro',
      isPro: true,
    ),
  ];

  static const _maxCaption = 120;
  static const _maxVideoDuration = Duration(seconds: 99);

  final _caption = TextEditingController();
  final _picker = ImagePicker();

  String? _selectedDuration;
  File? _media;
  Duration? _videoDuration;
  bool _isVideo = false;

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

  bool get _canLaunch => _media != null && _selectedDuration != null;

  /// Pick from the gallery.
  ///
  /// Video and image take different paths on the way up — one resumable and
  /// direct, the other proxied — so which was chosen is recorded here rather
  /// than guessed from the file extension later.
  ///
  /// Enforces a strict maximum duration of 1 minute 39 seconds (99 seconds)
  /// using the platform picker's trimmer and an explicit in-app duration
  /// check with guidance to cut/trim the video if it exceeds 99s.
  Future<void> _pick({required bool video}) async {
    try {
      final picked = video
          ? await _picker.pickVideo(
              source: ImageSource.gallery,
              maxDuration: _maxVideoDuration,
            )
          : await _picker.pickImage(
              source: ImageSource.gallery,
              // Enough for a full-bleed story on a high-density phone, and
              // small enough not to spend somebody's data on pixels no screen
              // will show.
              maxWidth: 1440,
              imageQuality: 85,
            );

      if (picked == null || !mounted) return;

      Duration? videoDuration;
      if (video) {
        final file = File(picked.path);
        final controller = VideoPlayerController.file(file);
        try {
          await controller.initialize();
          videoDuration = controller.value.duration;
        } catch (_) {
          if (mounted) {
            AppToast.show(
              context,
              message: 'Could not read video. Please choose a valid video.',
              type: ToastType.error,
            );
          }
          return;
        } finally {
          await controller.dispose();
        }

        if (videoDuration > _maxVideoDuration) {
          if (!mounted) return;
          _showVideoTooLongSheet(videoDuration);
          return;
        }
      }

      setState(() {
        _media = File(picked.path);
        _isVideo = video;
        _videoDuration = videoDuration;
      });
    } on Exception {
      if (mounted) {
        AppToast.show(
          context,
          message: 'That file could not be opened. Try another.',
          type: ToastType.error,
        );
      }
    }
  }

  void _showVideoTooLongSheet(Duration duration) {
    AppBottomSheet.show(
      context: context,
      child: _VideoTooLongSheet(
        duration: duration,
        maxDuration: _maxVideoDuration,
        onTrimAgain: () => _pick(video: true),
      ),
    );
  }

  void _post() {
    final media = _media;
    final tier = _selectedDuration;

    if (media == null || tier == null) return;

    context.read<StoriesBloc>().add(StoryPosted(
          file: media,
          isVideo: _isVideo,
          planTier: tier,
          caption: _caption.text.trim(),
        ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return BlocConsumer<StoriesBloc, StoriesState>(
      listenWhen: (previous, current) =>
          (current.message != null && previous.message != current.message) ||
          (current.posted && !previous.posted),
      listener: (context, state) {
        if (state.posted) {
          AppBottomSheet.show(
            context: context,
            child: _PostedSheet(isVideo: _isVideo),
          );

          setState(() {
            _media = null;
            _videoDuration = null;
            _selectedDuration = null;
            _caption.clear();
          });

          return;
        }

        AppToast.show(
          context,
          message: state.message!,
          type: ToastType.error,
        );
      },
      builder: (context, state) => Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: CustomAppBar(
          title: 'Post a story',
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
                    'Post a story',
                    style: textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Stories show up in Discover, so customers can find you '
                    'and sync in one tap.',
                    style: textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 24),

                  _UploadZone(
                    media: _media,
                    isVideo: _isVideo,
                    videoDuration: _videoDuration,
                    isUploading: state.isUploading,
                    progress: state.progress,
                    onPickVideo: () => _pick(video: true),
                    onPickImage: () => _pick(video: false),
                    onRemove: () => setState(() {
                      _media = null;
                      _videoDuration = null;
                    }),
                  ),
                  const SizedBox(height: 24),

                  const _SectionLabel('Caption'),
                  const SizedBox(height: 10),
                  _CaptionField(controller: _caption, maxLength: _maxCaption),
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
                    if (!_canLaunch && !state.isUploading)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          _media == null
                              ? 'Add a video or photo to continue'
                              : 'Choose how long it runs',
                          style: textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                    CustomButton.primary(
                      text: state.isUploading ? 'Uploading…' : 'Post story',
                      onPressed:
                          _canLaunch && !state.isUploading ? _post : null,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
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

/// Pick area before media is chosen; a summary row afterwards.
/// Caption field with a live remaining count.
///
/// Capped at the server's own limit so a caption cannot be typed in full and
/// then rejected on submit.
class _CaptionField extends StatelessWidget {
  final TextEditingController controller;
  final int maxLength;

  const _CaptionField({required this.controller, required this.maxLength});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = maxLength - controller.text.characters.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        TextField(
          controller: controller,
          maxLines: 3,
          maxLength: maxLength,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'Say what customers will find, in a line.',
            filled: true,
            fillColor: theme.colorScheme.surface,
            counterText: '',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(kDefaultBorderRadius),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$remaining left',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurface
                .withValues(alpha: remaining < 20 ? 0.8 : 0.4),
          ),
        ),
      ],
    );
  }
}

class _UploadZone extends StatelessWidget {
  final File? media;
  final bool isVideo;
  final Duration? videoDuration;
  final bool isUploading;
  final double progress;

  final VoidCallback onPickVideo;
  final VoidCallback onPickImage;
  final VoidCallback onRemove;

  const _UploadZone({
    required this.media,
    required this.isVideo,
    this.videoDuration,
    required this.isUploading,
    required this.progress,
    required this.onPickVideo,
    required this.onPickImage,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final file = media;

    if (file != null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(kDefaultBorderRadius),
          border: Border.all(color: kPrimaryColor),
        ),
        child: Column(
          children: [
            Row(
              children: [
                SizedBox(
                  width: 56,
                  height: 72,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(kDefaultBorderRadius),
                    child: isVideo
                        ? Container(
                            color: kPrimaryColor.withValues(alpha: 0.1),
                            child: const Icon(
                              CupertinoIcons.play_fill,
                              color: kPrimaryColor,
                              size: 22,
                            ),
                          )
                        : Image.file(file, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        file.uri.pathSegments.last,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyLarge
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      // Formatted video duration and file size
                      Text(
                        isVideo && videoDuration != null
                            ? '${formatDuration(videoDuration!)} · ${_size(file)}'
                            : _size(file),
                        style: textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isUploading)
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
            if (isUploading) ...[
              const SizedBox(height: 12),
              // A forty-megabyte video on a slow link needs to look like it
              // is doing something, or people kill the app halfway.
              LinearProgressIndicator(value: progress == 0 ? null : progress),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${(progress * 100).round()}% uploaded',
                  style: textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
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
            child: const Icon(
              CupertinoIcons.cloud_upload,
              color: kPrimaryColor,
              size: 26,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Add your story',
            style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'Up to 1m 39s of video (99s max), or a single photo.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: onPickVideo,
                icon: const Icon(CupertinoIcons.videocam, size: 18),
                label: const Text('Video'),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: onPickImage,
                icon: const Icon(CupertinoIcons.photo, size: 18),
                label: const Text('Photo'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    final mStr = minutes.toString().padLeft(2, '0');
    final sStr = seconds.toString().padLeft(2, '0');
    return '$mStr:$sStr';
  }

  static String _size(File file) {
    final bytes = file.lengthSync();

    if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';

    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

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

/// Posted, but not live.
///
/// The distinction matters: video still has to encode, and every story waits
/// for moderation before a customer sees it. Telling a merchant their story is
/// running when it is queued means they will read their reach as a failure
/// rather than as a delay.
class _PostedSheet extends StatelessWidget {
  const _PostedSheet({required this.isVideo});

  final bool isVideo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              const Icon(
                CupertinoIcons.checkmark_circle,
                color: kPrimaryColor,
                size: 26,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Uploaded',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            isVideo
                ? 'Your video is being processed, then reviewed before it '
                    'goes into Discover. That usually takes a few minutes.'
                : 'Your photo is being reviewed before it goes into '
                    'Discover. That usually takes a few minutes.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'The clock starts when it goes live, not now.',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 20),
          CustomButton.primary(
            text: 'Done',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/// Displayed when a chosen video exceeds the 1m 39s (99s) maximum duration limit.
/// Guides the merchant to trim or cut the video before uploading.
class _VideoTooLongSheet extends StatelessWidget {
  const _VideoTooLongSheet({
    required this.duration,
    required this.maxDuration,
    required this.onTrimAgain,
  });

  final Duration duration;
  final Duration maxDuration;
  final VoidCallback onTrimAgain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  CupertinoIcons.scissors,
                  color: Colors.amber,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Video Exceeds 1m 39s',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'The selected video is ${_UploadZone.formatDuration(duration)}, but stories cannot exceed ${_UploadZone.formatDuration(maxDuration)} (1 minute 39 seconds).',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(kDefaultBorderRadius),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  CupertinoIcons.info_circle,
                  size: 18,
                  color: kPrimaryColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'To trim your video, open your phone Gallery / Photos app, tap Edit > Trim to under 1m 39s, and save.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          CustomButton.primary(
            text: 'Choose Trimmed Video',
            onPressed: () {
              Navigator.of(context).pop();
              onTrimAgain();
            },
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
