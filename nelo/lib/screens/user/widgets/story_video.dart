import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Plays a story's video.
///
/// Bunny serves HLS, which `video_player` handles natively on iOS and through
/// ExoPlayer on Android — there is no separate HLS package to add.
///
/// The URL is signed and short-lived, so it is opened once and never cached.
/// The signature outlives the running time by design; if it does lapse mid-play
/// the player surfaces an error and the viewer moves on rather than hanging on
/// a black frame.
class StoryVideo extends StatefulWidget {
  const StoryVideo({
    super.key,
    required this.url,
    required this.paused,
    this.onPosition,
    this.onCompleted,
  });

  final String url;

  /// Long-press pauses the story; the video has to follow.
  final bool paused;

  /// Fired as playback advances, so the caller can report watch time.
  final ValueChanged<Duration>? onPosition;

  final VoidCallback? onCompleted;

  @override
  State<StoryVideo> createState() => _StoryVideoState();
}

class _StoryVideoState extends State<StoryVideo> {
  VideoPlayerController? _controller;
  bool _failed = false;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void didUpdateWidget(StoryVideo oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.url != widget.url) {
      _dispose();
      _open();
      return;
    }

    if (oldWidget.paused != widget.paused) {
      widget.paused ? _controller?.pause() : _controller?.play();
    }
  }

  Future<void> _open() async {
    final controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _controller = controller;

    controller.addListener(_onTick);

    try {
      await controller.initialize();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
      return;
    }

    if (!mounted) {
      controller.dispose();
      return;
    }

    await controller.setLooping(false);

    if (!widget.paused) await controller.play();

    setState(() {});
  }

  void _onTick() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    widget.onPosition?.call(controller.value.position);

    // Fired once: the listener keeps ticking after the end, and advancing the
    // story twice would skip one.
    final duration = controller.value.duration;
    final ended = duration > Duration.zero &&
        controller.value.position >= duration &&
        !controller.value.isPlaying;

    if (ended && !_completed) {
      _completed = true;
      widget.onCompleted?.call();
    }
  }

  void _dispose() {
    _controller?.removeListener(_onTick);
    _controller?.dispose();
    _controller = null;
    _completed = false;
    _failed = false;
  }

  @override
  void dispose() {
    _dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Container(
        color: Colors.grey[900],
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.videocam_off_outlined, color: Colors.white54, size: 48),
            SizedBox(height: 12),
            Text('This video could not be played',
                style: TextStyle(color: Colors.white70)),
          ],
        ),
      );
    }

    final controller = _controller;

    if (controller == null || !controller.value.isInitialized) {
      return Container(
        color: Colors.black,
        child: Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
    }

    // Cover, to match how images fill the frame.
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: controller.value.size.width,
        height: controller.value.size.height,
        child: VideoPlayer(controller),
      ),
    );
  }
}
