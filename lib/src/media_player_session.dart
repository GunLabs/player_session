import 'package:flutter/foundation.dart';

import 'backend/media_backend_selector.dart';
import 'media_player_value.dart';

/// open 后首要初始化路径。
enum MediaPlayerOpenPrimaryAction {
  /// 系统 AVPlayer 标准 controller。
  initializeSystem,

  /// 系统 AVPlayer + platform view / FlutterAVPlayerView。
  initializeSystemPlatformView,

  /// media_kit 后端。
  initializeMediaKit,
}

/// 一次 open 的纯决策计划（无 IO）。
@immutable
class MediaPlayerOpenPlan {
  const MediaPlayerOpenPlan({
    required this.backend,
    required this.disposePreviousControllers,
    required this.usePlatformViewForSystemPlayer,
    required this.useAvPlayerView,
    required this.primaryAction,
    required this.sourcePath,
  });

  final MediaPlayerBackend backend;
  final bool disposePreviousControllers;
  final bool usePlatformViewForSystemPlayer;
  final bool useAvPlayerView;
  final MediaPlayerOpenPrimaryAction primaryAction;
  final String sourcePath;
}

/// open / backend 选择与 fallback 决策。
abstract final class MediaPlayerSessionOpenPolicy {
  static MediaPlayerOpenPlan planOpen({
    required String sourcePath,
    required bool isIOS,
    required bool preferPlatformViewOnIOS,
    required bool enableAvPlayerView,
    required MediaPlayerBackend? currentBackend,
    MediaBackendSelector selector = const MediaBackendSelector(),
  }) {
    final MediaPlayerBackend backend = selector.select(
      sourcePath: sourcePath,
      isIOS: isIOS,
    );
    final bool disposePrevious =
        currentBackend != null && currentBackend != backend;
    final bool usePlatformView =
        preferPlatformViewOnIOS &&
        backend == MediaPlayerBackend.system &&
        isIOS;
    final bool useAvPlayerView =
        enableAvPlayerView && backend == MediaPlayerBackend.system && isIOS;
    final MediaPlayerOpenPrimaryAction primaryAction;
    if (backend == MediaPlayerBackend.system) {
      primaryAction = useAvPlayerView
          ? MediaPlayerOpenPrimaryAction.initializeSystemPlatformView
          : MediaPlayerOpenPrimaryAction.initializeSystem;
    } else {
      primaryAction = MediaPlayerOpenPrimaryAction.initializeMediaKit;
    }
    return MediaPlayerOpenPlan(
      backend: backend,
      disposePreviousControllers: disposePrevious,
      usePlatformViewForSystemPlayer: usePlatformView,
      useAvPlayerView: useAvPlayerView,
      primaryAction: primaryAction,
      sourcePath: sourcePath,
    );
  }

  /// 系统后端失败后的 media_kit fallback 计划。
  static MediaPlayerOpenPlan planSystemFallback({
    required String sourcePath,
    required MediaPlayerBackend? currentBackend,
  }) {
    return MediaPlayerOpenPlan(
      backend: MediaPlayerBackend.mediaKit,
      disposePreviousControllers:
          currentBackend != null &&
          currentBackend != MediaPlayerBackend.mediaKit,
      usePlatformViewForSystemPlayer: false,
      useAvPlayerView: false,
      primaryAction: MediaPlayerOpenPrimaryAction.initializeMediaKit,
      sourcePath: sourcePath,
    );
  }

  /// 本地路径是否应按网络 URL 处理（http/https）。
  static bool isNetworkSource(String sourcePath) {
    final Uri? uri = Uri.tryParse(sourcePath);
    return uri != null && (uri.isScheme('http') || uri.isScheme('https'));
  }
}

/// 播放引擎会话状态快照（与 Widget mount 无关）。
@immutable
class MediaPlayerSessionSnapshot {
  const MediaPlayerSessionSnapshot({
    required this.hasSource,
    required this.initialized,
    required this.playing,
    required this.position,
    required this.duration,
    this.sourcePath,
    this.playbackSpeed = 1.0,
    this.volume = 1.0,
  });

  final bool hasSource;
  final bool initialized;
  final bool playing;
  final Duration position;
  final Duration duration;
  final String? sourcePath;
  final double playbackSpeed;
  final double volume;

  static const empty = MediaPlayerSessionSnapshot(
    hasSource: false,
    initialized: false,
    playing: false,
    position: Duration.zero,
    duration: Duration.zero,
  );

  MediaPlayerSessionSnapshot copyWith({
    bool? hasSource,
    bool? initialized,
    bool? playing,
    Duration? position,
    Duration? duration,
    String? sourcePath,
    double? playbackSpeed,
    double? volume,
    bool clearSourcePath = false,
  }) {
    return MediaPlayerSessionSnapshot(
      hasSource: hasSource ?? this.hasSource,
      initialized: initialized ?? this.initialized,
      playing: playing ?? this.playing,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      sourcePath: clearSourcePath ? null : (sourcePath ?? this.sourcePath),
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      volume: volume ?? this.volume,
    );
  }

  /// 从 [PlayerValue] 投影 session 快照（保留 speed/volume/source）。
  factory MediaPlayerSessionSnapshot.fromPlayerValue(
    PlayerValue value, {
    String? sourcePath,
    double playbackSpeed = 1.0,
    double volume = 1.0,
  }) {
    return MediaPlayerSessionSnapshot(
      hasSource: sourcePath != null && sourcePath.isNotEmpty,
      initialized: value.initialized,
      playing: value.playing,
      position: value.position,
      duration: value.duration,
      sourcePath: sourcePath,
      playbackSpeed: playbackSpeed,
      volume: volume,
    );
  }
}

/// Session 级纯决策（无 Flutter 控件 / 无 backend IO）。
abstract final class MediaPlayerSessionPolicy {
  /// 是否可在当前 snapshot 上 seek。
  static bool canSeek(MediaPlayerSessionSnapshot snapshot) {
    return snapshot.initialized && snapshot.duration > Duration.zero;
  }

  /// 是否可 toggle 播放（已初始化即可）。
  static bool canTogglePlay(MediaPlayerSessionSnapshot snapshot) {
    return snapshot.initialized && snapshot.hasSource;
  }

  /// 钳位 seek 目标。
  static Duration clampSeek({
    required Duration target,
    required Duration duration,
  }) {
    if (duration <= Duration.zero) {
      return Duration.zero;
    }
    if (target < Duration.zero) {
      return Duration.zero;
    }
    if (target > duration) {
      return duration;
    }
    return target;
  }

  /// 进度比例 → 绝对位置；duration 无效时返回 null。
  static Duration? seekTargetFromFraction({
    required double fraction,
    required Duration duration,
  }) {
    if (duration <= Duration.zero) {
      return null;
    }
    final int maxMilliseconds = duration.inMilliseconds;
    final int targetMilliseconds = (maxMilliseconds * fraction).round();
    final int clamped = targetMilliseconds.clamp(0, maxMilliseconds).toInt();
    return Duration(milliseconds: clamped);
  }

  /// 相对偏移后的目标位置；duration 无效时返回 null。
  static Duration? seekTargetFromDelta({
    required Duration position,
    required Duration duration,
    required Duration delta,
  }) {
    if (duration <= Duration.zero) {
      return null;
    }
    return clampSeek(target: position + delta, duration: duration);
  }

  /// 音量钳到 \[0, 1\]。
  static double clampVolume(double volume) => volume.clamp(0.0, 1.0);

  /// 倍速下限/上限（与常见 UI 选项对齐）。
  static double clampPlaybackSpeed(double speed) {
    if (speed <= 0) {
      return 0.25;
    }
    if (speed > 4.0) {
      return 4.0;
    }
    return speed;
  }

  /// app lifecycle 是否应 pause 本地后端。
  static bool shouldPauseOnBackground({
    required bool pauseOnBackground,
    required bool isPlaying,
  }) {
    return pauseOnBackground && isPlaying;
  }

}

/// 播放引擎会话核（D-11）：持有 snapshot + backend，暴露 open/seek 决策面。
///
/// IO 仍由 [PlayerSession] / backend adapter 执行；本 module 保证
/// **locality**：open 计划 / seek / lifecycle 单点可测，不依赖 Widget mount。
final class MediaPlayerSession {
  MediaPlayerSession({
    MediaPlayerSessionSnapshot? initial,
    MediaBackendSelector selector = const MediaBackendSelector(),
  }) : _snapshot = initial ?? MediaPlayerSessionSnapshot.empty,
       _selector = selector;

  final MediaBackendSelector _selector;
  MediaPlayerSessionSnapshot _snapshot;
  MediaPlayerBackend? _backend;

  MediaPlayerSessionSnapshot get snapshot => _snapshot;
  MediaPlayerBackend? get backend => _backend;

  /// 绑定/更换片源（尚未 initialized）。
  void openSource(String path) {
    final String trimmed = path.trim();
    _snapshot = MediaPlayerSessionSnapshot(
      hasSource: trimmed.isNotEmpty,
      initialized: false,
      playing: false,
      position: Duration.zero,
      duration: Duration.zero,
      sourcePath: trimmed.isEmpty ? null : trimmed,
      playbackSpeed: _snapshot.playbackSpeed,
      volume: _snapshot.volume,
    );
  }

  /// 规划 open：更新 source + backend，返回可执行计划。
  MediaPlayerOpenPlan planOpen({
    required String sourcePath,
    required bool isIOS,
    required bool preferPlatformViewOnIOS,
    required bool enableAvPlayerView,
  }) {
    openSource(sourcePath);
    final MediaPlayerOpenPlan plan = MediaPlayerSessionOpenPolicy.planOpen(
      sourcePath: sourcePath,
      isIOS: isIOS,
      preferPlatformViewOnIOS: preferPlatformViewOnIOS,
      enableAvPlayerView: enableAvPlayerView,
      currentBackend: _backend,
      selector: _selector,
    );
    _backend = plan.backend;
    return plan;
  }

  /// 系统后端失败：切换到 media_kit 计划。
  MediaPlayerOpenPlan planSystemFallback({required String sourcePath}) {
    final MediaPlayerOpenPlan plan = MediaPlayerSessionOpenPolicy.planSystemFallback(
      sourcePath: sourcePath,
      currentBackend: _backend,
    );
    _backend = plan.backend;
    return plan;
  }

  /// 记录当前活跃 backend（IO 成功后可选同步）。
  void noteBackend(MediaPlayerBackend backend) {
    _backend = backend;
  }

  /// 用 backend 推送的 [PlayerValue] 刷新进度/播放态。
  void applyPlayerValue(PlayerValue value) {
    _snapshot = MediaPlayerSessionSnapshot.fromPlayerValue(
      value,
      sourcePath: _snapshot.sourcePath,
      playbackSpeed: _snapshot.playbackSpeed,
      volume: _snapshot.volume,
    );
  }

  /// 解析绝对 seek；不可 seek 时返回 null。
  Duration? resolveSeek(Duration target) {
    if (!MediaPlayerSessionPolicy.canSeek(_snapshot)) {
      return null;
    }
    return MediaPlayerSessionPolicy.clampSeek(
      target: target,
      duration: _snapshot.duration,
    );
  }

  /// 解析比例 seek。
  Duration? resolveSeekFraction(double fraction) {
    if (!MediaPlayerSessionPolicy.canSeek(_snapshot)) {
      return null;
    }
    return MediaPlayerSessionPolicy.seekTargetFromFraction(
      fraction: fraction,
      duration: _snapshot.duration,
    );
  }

  /// 解析相对 seek。
  Duration? resolveSeekBy(Duration delta) {
    if (!MediaPlayerSessionPolicy.canSeek(_snapshot)) {
      return null;
    }
    return MediaPlayerSessionPolicy.seekTargetFromDelta(
      position: _snapshot.position,
      duration: _snapshot.duration,
      delta: delta,
    );
  }

  /// 记录倍速（clamp 后）。
  double setPlaybackSpeed(double speed) {
    final double next = MediaPlayerSessionPolicy.clampPlaybackSpeed(speed);
    _snapshot = _snapshot.copyWith(playbackSpeed: next);
    return next;
  }

  /// 记录音量（clamp 后）。
  double setVolume(double volume) {
    final double next = MediaPlayerSessionPolicy.clampVolume(volume);
    _snapshot = _snapshot.copyWith(volume: next);
    return next;
  }

  /// 清空源（dispose 路径）。
  void clear() {
    _backend = null;
    _snapshot = MediaPlayerSessionSnapshot.empty.copyWith(
      playbackSpeed: _snapshot.playbackSpeed,
      volume: _snapshot.volume,
    );
  }
}
