import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import 'media_player_buffer_span_math.dart';
import 'media_player_value.dart';
import 'video_display_size.dart';

/// 系统 AVPlayer 后端 open 参数（与 Widget 解耦的可注入面）。
final class MediaPlayerSystemOpenRequest {
  const MediaPlayerSystemOpenRequest({
    required this.path,
    required this.loop,
    required this.autoPlay,
    required this.usePlatformView,
    required this.playbackSpeed,
    required this.volume,
  });

  final String path;
  final bool loop;
  final bool autoPlay;
  final bool usePlatformView;
  final double playbackSpeed;
  final double volume;
}

/// 系统后端 open 产物。
final class MediaPlayerSystemOpenResult {
  const MediaPlayerSystemOpenResult({
    required this.controller,
    required this.listener,
  });

  final VideoPlayerController controller;
  final VoidCallback listener;
}

/// 系统后端 open 实现（无 Flutter Widget；由 kit State 注入 log/callback）。
abstract final class MediaPlayerSystemOpener {
  static bool isNetworkPath(String path) {
    final Uri? uri = Uri.tryParse(path);
    return uri != null && (uri.isScheme('http') || uri.isScheme('https'));
  }

  /// 创建并 initialize [VideoPlayerController]；listener 写入 [onValue]。
  static Future<MediaPlayerSystemOpenResult> open({
    required MediaPlayerSystemOpenRequest request,
    required void Function(String message) log,
    required PlayerValue Function() readValue,
    required void Function(PlayerValue next) writeValue,
    required void Function() onPlaying,
    required void Function() onPausedOrBufferingKeepVisible,
    required void Function() onCompleted,
    required bool Function() isLoop,
    bool Function()? isCurrent,
  }) async {
    final bool isNetwork = isNetworkPath(request.path);
    log('System backend init start. isNetwork=$isNetwork');

    final Uri? uri = Uri.tryParse(request.path);
    final VideoPlayerController controller = isNetwork
        ? VideoPlayerController.networkUrl(
            uri!,
            viewType: request.usePlatformView
                ? VideoViewType.platformView
                : VideoViewType.textureView,
          )
        : VideoPlayerController.file(
            File(request.path),
            viewType: request.usePlatformView
                ? VideoViewType.platformView
                : VideoViewType.textureView,
          );

    try {
      // 插件循环只 seek 到开头。这里关掉，改由下面的监听回到开头再播。
      await controller.setLooping(false);
      await controller.initialize();
      log(
        'System backend controller initialized. duration=${controller.value.duration} size=${controller.value.size}',
      );

      bool? lastPlaying;
      bool? lastBuffering;
      bool completionFired = false;
      var restarting = false;

      void listener() {
        final VideoPlayerValue v = controller.value;
        final Duration duration = v.duration;
        final Duration position = v.position;
        final bool completed =
            duration > Duration.zero &&
            position >= duration - const Duration(milliseconds: 200);

        if (lastPlaying != v.isPlaying) {
          lastPlaying = v.isPlaying;
          log(
            'VideoPlayer playing=${v.isPlaying} buffering=${v.isBuffering} position=$position duration=$duration',
          );
        }
        if (lastBuffering != v.isBuffering) {
          lastBuffering = v.isBuffering;
          log(
            'VideoPlayer buffering changed -> ${v.isBuffering} position=$position',
          );
        }

        writeValue(
          readValue().copyWith(
            initialized: v.isInitialized,
            playing: v.isPlaying,
            buffering: v.isBuffering,
            completed: completed,
            position: position,
            duration: duration,
            videoSize: resolveSystemVideoDisplaySize(v),
            buffered: MediaPlayerBufferSpans.fromRanges([
              for (final DurationRange range in v.buffered)
                (start: range.start, end: range.end),
            ]),
          ),
        );

        if (v.isPlaying) {
          onPlaying();
        } else {
          onPausedOrBufferingKeepVisible();
        }

        final bool naturalEnd =
            duration > Duration.zero &&
            position >= duration - const Duration(milliseconds: 40);
        if (completed &&
            isLoop() &&
            !restarting &&
            (v.isPlaying || naturalEnd)) {
          restarting = true;
          unawaited(() async {
            try {
              await controller.seekTo(Duration.zero);
              await controller.play();
            } catch (_) {
              restarting = false;
            }
          }());
        } else if (completed && !isLoop() && !completionFired) {
          completionFired = true;
          onCompleted();
        } else if (!completed) {
          completionFired = false;
          restarting = false;
        }
      }

      controller.addListener(listener);
      listener();

      try {
        await controller.setPlaybackSpeed(request.playbackSpeed);
      } catch (e) {
        log('setPlaybackSpeed failed on system backend: $e');
      }
      try {
        await controller.setVolume(request.volume);
      } catch (e) {
        log('setVolume failed on system backend: $e');
      }

      if (request.autoPlay && (isCurrent?.call() ?? true)) {
        log('AutoPlay: calling play()');
        await controller.play();
        log(
          'AutoPlay: play() issued. playing=${controller.value.isPlaying} buffering=${controller.value.isBuffering}',
        );
      }

      return MediaPlayerSystemOpenResult(
        controller: controller,
        listener: listener,
      );
    } catch (error, stackTrace) {
      try {
        final cleanup = controller.dispose();
        if (controller.value.isInitialized || controller.value.hasError) {
          await cleanup;
        } else {
          // shortcut: video_player 2.11.1 create 失败后 dispose 不返，observer 可能保留；上游修复后删除此分支。
          await cleanup.timeout(const Duration(seconds: 1));
        }
      } catch (cleanupError) {
        log('Failed open cleanup failed: $cleanupError');
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}
