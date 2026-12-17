import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_to_airplay/flutter_to_airplay.dart';
import 'package:video_player/video_player.dart';
// video_player_avfoundation 2.9.4 的 messages 不在插件公开 API 里。
// ignore: implementation_imports
import 'package:video_player_avfoundation/src/messages.g.dart' as avfoundation;

/// 系统播放器的视频 surface 执行 adapter。
///
/// 这里集中处理 Flutter video_player 的 texture/platform-view 选择以及
/// AVFoundation platform view 的创建；上层 Widget 不接触原生 pigeon 消息。
abstract final class MediaPlayerNativeSurfaceAdapter {
  /// 根据宿主偏好与平台创建系统播放器 surface。
  static Widget build({
    required VideoPlayerController controller,
    required BoxFit fit,
    required bool usePlatformViewOnIos,
    bool? isIOS,
  }) {
    final bool usePlatformView =
        usePlatformViewOnIos && (isIOS ?? Platform.isIOS);
    if (usePlatformView) {
      return SizedBox.expand(child: _buildIosPlatformView(controller));
    }

    final Size? size = controller.value.isInitialized
        ? controller.value.size
        : null;
    final double width = size?.width == 0 ? 1 : (size?.width ?? 1);
    final double height = size?.height == 0 ? 1 : (size?.height ?? 1);

    return FittedBox(
      fit: fit,
      child: SizedBox(
        width: width,
        height: height,
        child: VideoPlayer(controller),
      ),
    );
  }

  /// 创建透明 hit-test 的 iOS platform view。
  static Widget _buildIosPlatformView(VideoPlayerController controller) {
    final avfoundation.PlatformVideoViewCreationParams creationParams =
        avfoundation.PlatformVideoViewCreationParams(
          // ignore: invalid_use_of_visible_for_testing_member
          playerId: controller.playerId,
        );

    return UiKitView(
      viewType: 'plugins.flutter.dev/video_player_ios',
      hitTestBehavior: PlatformViewHitTestBehavior.transparent,
      creationParams: creationParams,
      creationParamsCodec:
          avfoundation.AVFoundationVideoPlayerApi.pigeonChannelCodec,
    );
  }

  /// 创建 FlutterAVPlayerView surface。
  static Widget buildAvPlayerView({
    required String keySource,
    required bool isNetwork,
    required String? servedUrl,
    required String sourcePath,
    required bool loop,
  }) {
    return FlutterAVPlayerView(
      key: ValueKey<String>('avplayer-$keySource'),
      urlString: servedUrl,
      filePath: (!isNetwork && servedUrl == null) ? sourcePath : null,
      autoLoop: loop,
    );
  }
}
