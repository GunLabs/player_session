import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart';
import 'package:video_player/video_player.dart';

import 'backend/media_backend_selector.dart';
import 'media_player_session.dart';

/// 活跃后端上的播放控制（toggle / seek / speed / volume / stop / pause）。
///
/// 与 Widget State 解耦：session 负责钳位与 clamp，本 module 只驱动 controller。
abstract final class MediaPlayerPlaybackOps {
  static Future<void> toggle({
    required MediaPlayerBackend? backend,
    required VideoPlayerController? system,
    required Player? mediaKit,
    required bool mediaKitPlaying,
    required void Function(String message) log,
    required VoidCallback onPausedKeepVisible,
    required VoidCallback onPlayingShowControls,
  }) async {
    if (backend == MediaPlayerBackend.system) {
      final VideoPlayerController? controller = system;
      if (controller == null) return;
      log(
        'Toggle playback (system). playing=${controller.value.isPlaying} buffering=${controller.value.isBuffering} position=${controller.value.position}',
      );
      if (controller.value.isPlaying) {
        await controller.pause();
        onPausedKeepVisible();
      } else {
        await controller.play();
        onPlayingShowControls();
      }
      return;
    }

    final Player? player = mediaKit;
    if (player == null) return;
    if (mediaKitPlaying) {
      await player.pause();
      onPausedKeepVisible();
    } else {
      await player.play();
      onPlayingShowControls();
    }
  }

  /// 继续播放，已经在播时不暂停。
  static Future<void> play({
    required MediaPlayerBackend? backend,
    required VideoPlayerController? system,
    required Player? mediaKit,
  }) async {
    if (backend == MediaPlayerBackend.system) {
      try {
        await system?.play();
      } catch (_) {}
      return;
    }
    try {
      await mediaKit?.play();
    } catch (_) {}
  }

  /// 应用 [session] 钳位后的倍速到后端；返回实际 speed。
  static Future<double> setPlaybackSpeed({
    required MediaPlayerSession session,
    required double speed,
    required MediaPlayerBackend? backend,
    required VideoPlayerController? system,
    required Player? mediaKit,
    required void Function(String message) log,
  }) async {
    final double next = session.setPlaybackSpeed(speed);
    log('setPlaybackSpeed requested: $next backend=$backend');
    if (backend == MediaPlayerBackend.system) {
      final VideoPlayerController? controller = system;
      if (controller == null) return next;
      await controller.setPlaybackSpeed(next);
      return next;
    }
    final Player? player = mediaKit;
    if (player == null) return next;
    await player.setRate(next);
    return next;
  }

  /// 应用 [session] 钳位后的音量；system 0–1，media_kit 0–100。
  static Future<double> setVolume({
    required MediaPlayerSession session,
    required double volume,
    required MediaPlayerBackend? backend,
    required VideoPlayerController? system,
    required Player? mediaKit,
    required void Function(String message) log,
  }) async {
    final double clamped = session.setVolume(volume);
    log('setVolume requested: $clamped backend=$backend');
    if (backend == MediaPlayerBackend.system) {
      final VideoPlayerController? controller = system;
      if (controller == null) return clamped;
      await controller.setVolume(clamped);
      return clamped;
    }
    final Player? player = mediaKit;
    if (player == null) return clamped;
    await player.setVolume(clamped * 100.0);
    return clamped;
  }

  /// fraction seek：session 解析目标后转 [seek]。
  static Future<void> seekToFraction({
    required MediaPlayerSession session,
    required double fraction,
    required Future<void> Function(Duration position) seekTo,
  }) async {
    final Duration? target = session.resolveSeekFraction(fraction);
    if (target == null) return;
    await seekTo(target);
  }

  /// 已初始化：session 钳位；未初始化：透传（restore-before-ready）。
  static Future<void> seek({
    required MediaPlayerSession session,
    required Duration position,
    required MediaPlayerBackend? backend,
    required VideoPlayerController? system,
    required Player? mediaKit,
    required bool isDisposed,
    required bool Function() isMounted,
    required bool Function(VideoPlayerController controller) isSameSystem,
  }) async {
    final Duration seekPosition =
        MediaPlayerSessionPolicy.canSeek(session.snapshot)
        ? MediaPlayerSessionPolicy.clampSeek(
            target: position,
            duration: session.snapshot.duration,
          )
        : position;
    if (backend == MediaPlayerBackend.system) {
      final VideoPlayerController? controller = system;
      if (controller == null || isDisposed) return;
      try {
        await controller.seekTo(seekPosition);
      } catch (_) {
        if (isDisposed || !isMounted() || !isSameSystem(controller)) {
          return;
        }
        rethrow;
      }
      return;
    }
    final Player? player = mediaKit;
    if (player == null) return;
    await player.seek(seekPosition);
  }

  static Future<void> stop({
    required MediaPlayerBackend? backend,
    required VideoPlayerController? system,
    required Player? mediaKit,
  }) async {
    if (backend == MediaPlayerBackend.system) {
      try {
        await system?.pause();
      } catch (_) {}
      return;
    }
    try {
      await mediaKit?.stop();
    } catch (_) {}
  }

  /// handoff / background：仅 pause，不 dispose。
  static Future<void> pause({
    required MediaPlayerBackend? backend,
    required VideoPlayerController? system,
    required Player? mediaKit,
  }) async {
    if (backend == MediaPlayerBackend.system) {
      try {
        await system?.pause();
      } catch (_) {}
      return;
    }
    try {
      await mediaKit?.pause();
    } catch (_) {}
  }
}
