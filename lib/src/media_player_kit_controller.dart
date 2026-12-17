import 'dart:async';

import 'media_player_embedded_tracks.dart';
import 'media_player_kit_controller_binding.dart';
import 'media_player_session.dart';
import 'media_player_value.dart';

/// 公共控制器,host 应用持有以从 widget 外部触发 [PlayerSession] 操作。
///
/// 典型场景:
///   - 组件树外的调用方反向控制播放（[togglePlayPause]、seek）
///   - 自定义 HUD / shortcut / 宿主控制条 seek
///
/// 用法:
/// ```dart
/// final controller = PlayerSessionController();
/// PlayerSession(
///   sourcePath: path,
///   controller: controller,
/// );
/// // later:
/// await controller.togglePlayPause();
/// await controller.seekToFraction(0.5);
/// ```
///
/// 一个 controller 实例同时只能绑定一个 widget;widget dispose 后 controller
/// 也会失活,需要新建或检查 [isAttached]。
class PlayerSessionController {
  PlayerSessionController();

  PlayerSessionControllerBinding? _binding;

  /// 当前是否已与一个活跃的 [PlayerSession] state 绑定。
  bool get isAttached => _binding != null;

  /// 当前播放器状态快照(未 attach 时为 null)。
  PlayerValue? get value => _binding?.currentValue();

  /// 切换播放/暂停。未 attach 时 no-op。
  Future<void> togglePlayPause() async {
    final b = _binding;
    if (b == null) return;
    await b.togglePlayPause();
  }

  /// 按进度比例 seek。未 attach 时 no-op。
  Future<void> seekToFraction(double fraction) async {
    final b = _binding;
    if (b == null) return;
    await b.seekToFraction(fraction);
  }

  /// 跳转到绝对时间。未 attach 时 no-op。
  Future<void> seekTo(Duration position) async {
    final b = _binding;
    if (b == null) return;
    await b.seekTo(position);
  }

  /// 设置播放倍速。未 attach 时 no-op。
  Future<void> setPlaybackSpeed(double speed) async {
    final b = _binding;
    if (b == null) return;
    await b.setPlaybackSpeed(speed);
  }

  /// 设置音量（0.0–1.0）。未 attach 时 no-op。
  Future<void> setVolume(double volume) async {
    final b = _binding;
    if (b == null) return;
    await b.setVolume(volume);
  }

  /// 投屏 handoff 前冻结本地播放（pause，不 dispose）。未 attach 时 no-op。
  Future<void> pauseForHandoff() async {
    final b = _binding;
    if (b == null) return;
    await b.pauseForHandoff();
  }

  /// 未 attach 时返回空列表。
  Future<PlayerEmbeddedTracks> readEmbeddedTracks() async {
    final b = _binding;
    if (b == null) return PlayerEmbeddedTracks.empty;
    return b.readEmbeddedTracks();
  }

  /// 未 attach 时返回 false。
  Future<bool> selectAudioTrack(String id) async {
    final b = _binding;
    if (b == null) return false;
    return b.selectAudioTrack(id);
  }

  /// 未 attach 时返回 false。`id` 为空表示关闭字幕轨。
  Future<bool> selectSubtitleTrack(String? id) async {
    final b = _binding;
    if (b == null) return false;
    return b.selectSubtitleTrack(id);
  }

  /// 未 attach 时返回 null。
  Future<String?> readChapterListProperty() async {
    final b = _binding;
    if (b == null) return null;
    return b.readChapterListProperty();
  }

  /// 相对当前进度偏移。未 attach 或 duration 无效时 no-op。
  Future<void> seekBy(Duration delta) async {
    final b = _binding;
    if (b == null) return;
    final v = b.currentValue();
    final Duration? target = MediaPlayerSessionPolicy.seekTargetFromDelta(
      position: v.position,
      duration: v.duration,
      delta: delta,
    );
    if (target == null) return;
    await b.seekTo(target);
  }

  /// Internal API — `_PlayerSessionState.initState` calls this.
  void attach(PlayerSessionControllerBinding binding) {
    _binding = binding;
  }

  /// Internal API — `_PlayerSessionState.dispose` / `didUpdateWidget` calls
  /// this. Detach is identity-checked so a re-attached controller is not
  /// nulled by a stale unmount.
  void detach(PlayerSessionControllerBinding binding) {
    if (identical(_binding, binding)) {
      _binding = null;
    }
  }
}
