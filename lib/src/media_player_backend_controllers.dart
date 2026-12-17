import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:video_player/video_player.dart';

import 'backend/media_backend_selector.dart';
import 'media_player_media_kit_opener.dart';
import 'media_player_system_opener.dart';

/// System + media_kit controller 槽位（与 Widget State 解耦的所有权）。
///
/// open 产物经 [attachSystem] / [attachMediaKit] 写入；dispose 摘除、
/// loop 模式、media_kit 订阅袋经本 module，避免 kit State 内散落生命周期。
final class MediaPlayerBackendControllers {
  VideoPlayerController? system;
  VoidCallback? systemListener;
  Player? mediaKit;
  VideoController? mediaKitVideo;
  final List<StreamSubscription<dynamic>> subscriptions =
      <StreamSubscription<dynamic>>[];

  bool get hasSystem => system != null;
  bool get hasMediaKit => mediaKit != null;

  void attachSystem(MediaPlayerSystemOpenResult opened) {
    system = opened.controller;
    systemListener = opened.listener;
  }

  void attachMediaKit(MediaPlayerMediaKitOpenResult opened) {
    mediaKit = opened.player;
    mediaKitVideo = opened.videoController;
  }

  Future<void> disposeSystem() async {
    final controller = system;
    final listener = systemListener;
    if (controller == null) return;
    if (listener != null) controller.removeListener(listener);
    await controller.dispose();
    if (identical(system, controller)) {
      systemListener = null;
      system = null;
    }
  }

  Future<void> disposeMediaKit() async {
    mediaKitVideo = null;
    await mediaKit?.dispose();
    mediaKit = null;
  }

  Future<void> cancelSubscriptions() async {
    for (final StreamSubscription<dynamic> subscription in subscriptions) {
      await subscription.cancel();
    }
    subscriptions.clear();
  }

  Future<void> disposeAll() async {
    await cancelSubscriptions();
    await disposeSystem();
    await disposeMediaKit();
  }

  /// 按当前后端设置循环；无 controller 时 no-op。
  Future<void> setLoopMode({
    required MediaPlayerBackend? backend,
    required bool loop,
  }) async {
    if (backend == MediaPlayerBackend.system) {
      final VideoPlayerController? controller = system;
      if (controller == null) return;
      // 插件循环只 seek 到开头，播完仍停着。真正的重播在系统监听里。
      await controller.setLooping(false);
      return;
    }
    final Player? player = mediaKit;
    if (player == null) return;
    // 单文件。loop-playlist 配 keep-open 时，一条视频播完仍会停。
    await player.setPlaylistMode(
      loop ? PlaylistMode.single : PlaylistMode.none,
    );
  }
}
