import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart' hide PlayerLog;

import 'media_player_open_uri.dart';
import 'player_log.dart';
import 'media_thumbnail_capture.dart';
import 'video_display_size.dart';

/// 导入管线的兼容结果：时长、入库宽高和截帧缩略图。
///
/// 保持历史上的四字段 named record，旧 record literal、pattern 和结构相等
/// 语义不因新增截帧时间而改变。
typedef VideoImportProbeResult = ({
  int? durationMs,
  int? width,
  int? height,
  Uint8List? thumbnailBytes,
});

/// 导入管线的详细结果，额外携带缩略图使用的有效采样时间。
typedef VideoImportProbeDetails = ({
  int? durationMs,
  int? width,
  int? height,
  int? thumbnailTimeMs,
  Uint8List? thumbnailBytes,
});

/// 提供对本地媒体文件基础信息的探测能力。
class MediaMetadataProbe {
  MediaMetadataProbe._();

  static bool _mediaKitReady = false;
  static bool _initializationLogged = false;

  /// 获取本地视频文件的时长（毫秒）。失败时返回 `null`。
  static Future<int?> probeVideoDurationMillis(String filePath) async {
    if (PlayerOpenUri.isNetwork(filePath)) return null;
    Player? player;
    try {
      await _ensureInitialized();
      if (!_mediaKitReady) {
        return null;
      }

      player = Player();
      final Future<Duration> durationFuture = player.stream.duration
          .firstWhere((Duration duration) => duration > Duration.zero)
          .timeout(const Duration(seconds: 8), onTimeout: () => Duration.zero);

      await player.open(
        Media(PlayerOpenUri.mediaUri(filePath)),
        play: false,
      );

      final Duration duration = await durationFuture;
      if (duration <= Duration.zero) {
        return null;
      }
      return duration.inMilliseconds;
    } catch (error, stackTrace) {
      if (kDebugMode) {
        PlayerLog.error(
          'Failed to probe duration for $filePath',
          error: error,
          stackTrace: stackTrace,
        );
      }
      return null;
    } finally {
      if (player != null) {
        await _disposePlayer(player);
      }
    }
  }

  /// 获取本地视频的显示分辨率（像素）。失败时返回 `null`。
  static Future<({int width, int height})?> probeVideoDimensions(
    String filePath,
  ) async {
    if (PlayerOpenUri.isNetwork(filePath)) return null;
    Player? player;
    try {
      await _ensureInitialized();
      if (!_mediaKitReady) {
        return null;
      }

      player = Player();
      // 默认可能是 vid=no,会导致拿不到 videoParams;探测尺寸时强制启用视频轨。
      final platform = player.platform;
      if (platform is NativePlayer) {
        await platform.setProperty('vid', 'auto');
      }

      final Future<({int width, int height})?> sizeFuture = player
          .stream
          .videoParams
          .map(orientedVideoStorageSize)
          .firstWhere((dims) => dims != null)
          .timeout(const Duration(seconds: 8), onTimeout: () => null);

      await player.open(
        Media(PlayerOpenUri.mediaUri(filePath)),
        play: false,
      );

      return await sizeFuture;
    } catch (error, stackTrace) {
      if (kDebugMode) {
        PlayerLog.error(
          'Failed to probe dimensions for $filePath',
          error: error,
          stackTrace: stackTrace,
        );
      }
      return null;
    } finally {
      if (player != null) {
        await _disposePlayer(player);
      }
    }
  }

  /// 导入专用：单次 Player 会话读取时长、入库宽高并截帧。
  static Future<VideoImportProbeResult?> probeVideoImportBundle(
    String filePath, {
    int thumbnailSeekMs = 1000,
  }) async {
    if (PlayerOpenUri.isNetwork(filePath)) return null;
    final details = await probeVideoImportBundleDetailed(
      filePath,
      thumbnailSeekMs: thumbnailSeekMs,
    );
    if (details == null) return null;
    return (
      durationMs: details.durationMs,
      width: details.width,
      height: details.height,
      thumbnailBytes: details.thumbnailBytes,
    );
  }

  /// 导入专用详细探测：兼容入口之外额外返回有效截帧采样时间。
  static Future<VideoImportProbeDetails?> probeVideoImportBundleDetailed(
    String filePath, {
    int thumbnailSeekMs = 1000,
  }) async {
    if (PlayerOpenUri.isNetwork(filePath)) return null;
    Player? player;
    try {
      await _ensureInitialized();
      if (!_mediaKitReady) {
        return null;
      }

      player = Player();
      final platform = player.platform;
      if (platform is NativePlayer) {
        await platform.setProperty('vid', 'auto');
      }

      final Future<Duration> durationFuture = player.stream.duration
          .firstWhere((Duration duration) => duration > Duration.zero)
          .timeout(const Duration(seconds: 8), onTimeout: () => Duration.zero);

      final Future<({int width, int height})?> sizeFuture = player
          .stream
          .videoParams
          .map(orientedVideoStorageSize)
          .firstWhere((dims) => dims != null)
          .timeout(const Duration(seconds: 8), onTimeout: () => null);

      await player.open(
        Media(PlayerOpenUri.mediaUri(filePath)),
        play: false,
      );

      final Duration duration = await durationFuture;
      final ({int width, int height})? dimensions = await sizeFuture;

      final int seekMs = thumbnailSeekMs < 0 ? 0 : thumbnailSeekMs;
      final thumbnail = await ThumbnailFrameCapture.capture(
        player: _MediaKitThumbnailCapturePlayer(
          player,
          maxDuration: duration > Duration.zero ? duration : null,
        ),
        requestedTime: Duration(milliseconds: seekMs),
      );

      return (
        durationMs: duration > Duration.zero ? duration.inMilliseconds : null,
        width: dimensions?.width,
        thumbnailTimeMs: thumbnail.timeMs,
        height: dimensions?.height,
        thumbnailBytes: thumbnail.bytes,
      );
    } catch (error, stackTrace) {
      if (kDebugMode) {
        PlayerLog.error(
          'Failed to probe import bundle for $filePath',
          error: error,
          stackTrace: stackTrace,
        );
      }
      return null;
    } finally {
      if (player != null) {
        await _disposePlayer(player);
      }
    }
  }

  /// 获取本地视频在指定时间点的截图字节。失败时返回 `null`。
  static Future<Uint8List?> generateThumbnailData(
    String filePath, {
    int seekMs = 1000,
    String format = 'image/jpeg',
  }) async {
    if (PlayerOpenUri.isNetwork(filePath)) return null;
    Player? player;
    try {
      await _ensureInitialized();
      if (!_mediaKitReady) {
        return null;
      }

      player = Player();
      // media_kit 默认 vid=no(无 VideoController 时不解码视频),
      // screenshot-raw 拿不到帧;headless 探测必须显式启用视频轨。
      final platform = player.platform;
      if (platform is NativePlayer) {
        await platform.setProperty('vid', 'auto');
      }
      await player.open(
        Media(PlayerOpenUri.mediaUri(filePath)),
        play: false,
      );

      final Duration targetPosition = Duration(
        milliseconds: seekMs < 0 ? 0 : seekMs,
      );
      if (targetPosition > Duration.zero) {
        await player.seek(targetPosition);
      }

      // 给底层解码一点时间，避免刚 open/seek 完就截图拿到空帧。
      await Future<void>.delayed(const Duration(milliseconds: 250));

      Uint8List? bytes = await player.screenshot(format: format);
      if (bytes != null && bytes.isNotEmpty) {
        return bytes;
      }

      // 某些平台在暂停态首帧还未就绪时需要短暂播放一次再截图。
      await player.play();
      await Future<void>.delayed(const Duration(milliseconds: 250));
      await player.pause();

      bytes = await player.screenshot(format: format);
      if (bytes == null || bytes.isEmpty) {
        return null;
      }
      return bytes;
    } catch (error, stackTrace) {
      if (kDebugMode) {
        PlayerLog.error(
          'Failed to generate thumbnail for $filePath',
          error: error,
          stackTrace: stackTrace,
        );
      }
      return null;
    } finally {
      if (player != null) {
        await _disposePlayer(player);
      }
    }
  }

  static Future<void> _ensureInitialized() async {
    if (_mediaKitReady) {
      return;
    }
    try {
      MediaKit.ensureInitialized();
      _mediaKitReady = true;
    } catch (error, stackTrace) {
      if (!_initializationLogged) {
        _initializationLogged = true;
        if (kDebugMode) {
          PlayerLog.error(
            'MediaKit initialization failed',
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
    }
  }

  static Future<void> _disposePlayer(Player player) async {
    try {
      await player.dispose().timeout(const Duration(seconds: 2));
    } catch (error, stackTrace) {
      if (kDebugMode) {
        PlayerLog.warn(
          'Player dispose did not complete within the safety window',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
  }
}

final class _MediaKitThumbnailCapturePlayer implements ThumbnailCapturePlayer {
  _MediaKitThumbnailCapturePlayer(this._player, {this.maxDuration});

  final Player _player;
  final Duration? maxDuration;

  @override
  Future<Duration?> seek(Duration position) async {
    final target = _clampSampleTime(position);
    if (target <= Duration.zero) return Duration.zero;
    return ThumbnailSeekConfirmation.seekAndConfirm(
      positions: _player.stream.position,
      target: target,
      seek: _player.seek,
    );
  }

  @override
  Future<Duration?> effectiveFallbackSampleTime({
    required Duration from,
    required Duration elapsed,
  }) async {
    try {
      final position = await _player.stream.position.first.timeout(
        const Duration(seconds: 1),
      );
      return _clampSampleTime(position);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<ThumbnailCaptureResult> captureFrame({
    required Duration sampleTime,
  }) async {
    // media_kit 没有把截图和 PTS 作为原子操作暴露。这里不读取截图后的
    // position 伪造 PTS，而是把截图字节绑定到调用方传入的采样语义。
    final Uint8List? bytes = await _player.screenshot(format: 'image/jpeg');
    return (
      timeMs: sampleTime.isNegative ? 0 : sampleTime.inMilliseconds,
      bytes: bytes,
    );
  }

  Duration _clampSampleTime(Duration value) {
    if (value.isNegative) return Duration.zero;
    final limit = maxDuration;
    if (limit == null || value <= limit) return value;
    return limit;
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();
}
