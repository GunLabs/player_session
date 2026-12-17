import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'media_player_native_surface_adapter.dart';

/// 系统 AVPlayer / VideoPlayer 视频层构建（无 kit State）。
abstract final class MediaPlayerSystemVideo {
  /// 系统后端视频 Widget。
  static Widget build({
    required VideoPlayerController controller,
    required BoxFit fit,
    required bool usePlatformViewOnIos,
  }) {
    return MediaPlayerNativeSurfaceAdapter.build(
      controller: controller,
      fit: fit,
      usePlatformViewOnIos: usePlatformViewOnIos,
    );
  }

  /// iOS platform view（透明 hit test）。
  static Widget transparentIosPlatformView(VideoPlayerController controller) {
    return MediaPlayerNativeSurfaceAdapter.build(
      controller: controller,
      fit: BoxFit.contain,
      usePlatformViewOnIos: true,
      isIOS: true,
    );
  }

  /// FlutterAVPlayerView 包装。
  static Widget avPlayerView({
    required String keySource,
    required bool isNetwork,
    required String? servedUrl,
    required String sourcePath,
    required bool loop,
  }) {
    return MediaPlayerNativeSurfaceAdapter.buildAvPlayerView(
      keySource: keySource,
      isNetwork: isNetwork,
      servedUrl: servedUrl,
      sourcePath: sourcePath,
      loop: loop,
    );
  }
}
