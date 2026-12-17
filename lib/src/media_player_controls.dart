import 'package:flutter/material.dart';

import 'media_player_value.dart';

/// 控制层构建器签名。
///
/// 宿主应用可通过实现此回调，自定义播放界面的交互与样式。
typedef PlayerControlsBuilder =
    Widget Function(BuildContext context, PlayerControlsContext controls);

/// 控制层上下文，封装播放器实例以及常用操作。
class PlayerControlsContext {
  PlayerControlsContext({
    required this.value,
    required this.isVisible,
    required this.togglePlayPause,
    this.play,
    required this.seekToFraction,
    required this.seekTo,
    required this.setPlaybackSpeed,
    required this.keepControlsVisible,
    required this.temporarilyShowControls,
    required this.hideControls,
    required this.airPlayAvailable,
    required this.airPlayDeviceName,
    required this.stopPlayback,
  });

  /// 当前状态快照。
  final PlayerValue value;

  /// 控制层当前是否可见。
  final bool isVisible;

  /// 切换播放/暂停。
  final VoidCallback togglePlayPause;

  /// 继续播放。播完重播时用它，不用切换，避免快照仍显示播放中时被停掉。
  final VoidCallback? play;

  /// 根据进度条比例拖动到指定位置。
  final ValueChanged<double> seekToFraction;

  /// 跳转到指定位置。
  final Future<void> Function(Duration position) seekTo;

  /// 调整播放速度。
  final Future<void> Function(double speed) setPlaybackSpeed;

  /// 强制保持控制层常显。
  final VoidCallback keepControlsVisible;

  /// 临时展示控制层，并在一段时间后自动隐藏。
  final VoidCallback temporarilyShowControls;

  /// 立即隐藏控制层。
  final VoidCallback hideControls;

  /// 当前播放后端是否支持 AirPlay（仅 iOS 原生播放时可用）。
  final bool airPlayAvailable;

  /// 当前 AirPlay 目标设备名称（仅当连接外部设备时可用）。
  final String? airPlayDeviceName;

  /// 立即停止当前播放（不影响 AirPlay 连接）。
  final Future<void> Function() stopPlayback;
}
