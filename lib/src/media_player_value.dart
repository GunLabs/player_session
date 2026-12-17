import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'media_player_buffer_spans.dart';

/// 播放器的当前状态快照。
///
/// 通过 [PlayerValue] 将 `media_kit` 的多个 Stream 聚合为一个不可变对象，
/// 便于在 UI 中监听与构建。
@immutable
class PlayerValue {
  const PlayerValue({
    required this.initialized,
    required this.playing,
    required this.buffering,
    required this.completed,
    required this.position,
    required this.duration,
    this.videoSize,
    this.buffered = const <PlayerBufferSpan>[],
    this.openFailed = false,
  });

  /// 播放器是否已完成初始化并成功加载媒体。
  final bool initialized;

  /// 是否正在播放。
  final bool playing;

  /// 是否处于缓冲状态。
  final bool buffering;

  /// 是否播放完成。
  final bool completed;

  /// 当前播放位置。
  final Duration position;

  /// 媒体总时长。
  final Duration duration;

  /// 视频校正旋转和像素比例后的显示尺寸。
  final Size? videoSize;

  /// 已缓冲区间。空列表表示没有可用缓冲。
  final List<PlayerBufferSpan> buffered;

  /// 网络地址最终打开失败。
  final bool openFailed;

  /// 用于初始空状态。
  static const PlayerValue uninitialized = PlayerValue(
    initialized: false,
    playing: false,
    buffering: false,
    completed: false,
    position: Duration.zero,
    duration: Duration.zero,
  );

  /// 生成带有变更字段的新实例。
  PlayerValue copyWith({
    bool? initialized,
    bool? playing,
    bool? buffering,
    bool? completed,
    Duration? position,
    Duration? duration,
    Size? videoSize,
    bool clearVideoSize = false,
    List<PlayerBufferSpan>? buffered,
    bool? openFailed,
  }) {
    return PlayerValue(
      initialized: initialized ?? this.initialized,
      playing: playing ?? this.playing,
      buffering: buffering ?? this.buffering,
      completed: completed ?? this.completed,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      videoSize: clearVideoSize ? null : (videoSize ?? this.videoSize),
      buffered: buffered ?? this.buffered,
      openFailed: openFailed ?? this.openFailed,
    );
  }
}
