import 'dart:async';

import 'package:media_kit/media_kit.dart' hide PlayerLog;
import 'package:media_kit_video/media_kit_video.dart';

import 'media_player_open_uri.dart';
import 'player_log.dart';

/// media_kit 后端 open 请求。
final class MediaPlayerMediaKitOpenRequest {
  const MediaPlayerMediaKitOpenRequest({
    required this.path,
    required this.autoPlay,
    required this.loop,
    required this.playbackSpeed,
    required this.volume,
  });

  final String path;
  final bool autoPlay;
  final bool loop;
  final double playbackSpeed;
  final double volume;
}

/// media_kit open 产物。
final class MediaPlayerMediaKitOpenResult {
  const MediaPlayerMediaKitOpenResult({
    required this.player,
    required this.videoController,
  });

  final Player player;
  final VideoController videoController;
}

/// media_kit 后端创建与 open（无 Flutter Widget）。
abstract final class MediaPlayerMediaKitOpener {
  /// 创建 Player/VideoController 并 open 本地文件或网络地址。
  ///
  /// 调用方负责在 !mounted 时 dispose [MediaPlayerMediaKitOpenResult.player]。
  static Future<MediaPlayerMediaKitOpenResult> open({
    required MediaPlayerMediaKitOpenRequest request,
    required void Function(Player player) attachListeners,
    // 保留旧调用方的回调与 await 语义，本地 player 模式始终由本次 open 设置。
    Future<void> Function(bool loop)? setLoopMode,
    bool Function()? isCurrent,
  }) async {
    MediaKit.ensureInitialized();
    final Player player = Player();
    final VideoController videoController = VideoController(player);

    try {
      unawaited(player.setRate(request.playbackSpeed));
      unawaited(player.setVolume(request.volume * 100.0));
      attachListeners(player);

      final String uri = PlayerOpenUri.mediaUri(request.path);
      await player.open(Media(uri), play: false);
      await player.setPlaylistMode(
        // 单文件。loop-playlist 配 keep-open 时，一条视频播完仍会停。
        request.loop ? PlaylistMode.single : PlaylistMode.none,
      );
      await setLoopMode?.call(request.loop);
      if (request.playbackSpeed != 1.0) {
        unawaited(player.setRate(request.playbackSpeed));
      }
      if (request.volume != 1.0) {
        unawaited(player.setVolume(request.volume * 100.0));
      }
      if (request.autoPlay && (isCurrent?.call() ?? true)) {
        await player.play();
      }

      return MediaPlayerMediaKitOpenResult(
        player: player,
        videoController: videoController,
      );
    } catch (error, stackTrace) {
      try {
        await player.dispose();
      } catch (cleanupError, cleanupStack) {
        PlayerLog.error(
          'Failed open cleanup failed',
          error: cleanupError,
          stackTrace: cleanupStack,
        );
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}
