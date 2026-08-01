import 'dart:async';

import 'package:nelo/data/repositories/discovery_repository.dart';

/// Tells the server how much of a story has been watched.
///
/// One of these per open story. Opening registers the view — which is what
/// starts the clock the server measures a claim against — and a heartbeat
/// every few seconds reports cumulative progress.
///
/// Cumulative, never a delta: a heartbeat lost on a bad connection would
/// otherwise cost the viewer the watch time it carried, and that time is what
/// decides whether they are paid.
///
/// Every call is best-effort. A story that plays but cannot be reported is a
/// viewer who misses out on ₦1, which is a far better failure than a viewer
/// staring at an error because the network dropped a heartbeat.
class StoryWatchReporter {
  StoryWatchReporter({
    required DiscoveryRepository discovery,
    this.interval = const Duration(seconds: 5),
  }) : _discovery = discovery;

  final DiscoveryRepository _discovery;

  /// Often enough that a viewer who closes the app mid-story keeps most of
  /// their progress; rare enough not to be chatty on a mobile connection.
  final Duration interval;

  int? _storyId;
  Duration _watched = Duration.zero;
  Duration _reported = Duration.zero;
  Timer? _timer;

  /// True once the server has said this view earned. Read by the UI.
  bool get qualified => _qualified;
  bool _qualified = false;

  /// Start following a story. Safe to call on every slide change.
  void open(int storyId) {
    if (_storyId == storyId) return;

    stop();

    _storyId = storyId;
    _watched = Duration.zero;
    _reported = Duration.zero;
    _qualified = false;

    // Registers the view and starts the server's elapsed-time clock. Without
    // it the first heartbeat has nothing to be measured against and is clamped
    // to almost nothing.
    unawaited(_swallow(_discovery.story(storyId)));

    _timer = Timer.periodic(interval, (_) => _flush());
  }

  /// Report the furthest point reached, from the player.
  void progress(Duration position) {
    if (position > _watched) _watched = position;
  }

  /// Send now — on close, or when the story ends.
  Future<void> flush() => _flush();

  void stop() {
    _timer?.cancel();
    _timer = null;
    _storyId = null;
  }

  Future<void> _flush() async {
    final storyId = _storyId;

    // Nothing new to say. The server only moves the number up, so re-sending
    // the same total is a wasted round trip.
    if (storyId == null || _watched <= _reported) return;

    final sending = _watched;

    try {
      final result = await _discovery.reportWatch(storyId, sending.inSeconds);

      _reported = sending;
      _qualified = result.qualified;
    } catch (_) {
      // Left unreported so the next heartbeat carries it instead.
    }
  }

  Future<void> _swallow(Future<void> future) async {
    try {
      await future;
    } catch (_) {
      // A view that cannot be registered still plays.
    }
  }
}
