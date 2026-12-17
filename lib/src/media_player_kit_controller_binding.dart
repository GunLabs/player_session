import 'media_player_embedded_tracks.dart';
import 'media_player_value.dart';

/// Internal binding interface implemented by `_PlayerSessionState` so the
/// public [PlayerSessionController] can delegate to it without exposing
/// the state class. Apps should not implement this — it is an internal
/// contract between widget and controller.
abstract class PlayerSessionControllerBinding {
  /// Current snapshot of player state.
  PlayerValue currentValue();

  /// Toggle play / pause on the underlying backend.
  Future<void> togglePlayPause();

  /// Seek by progress fraction in \[0, 1\].
  Future<void> seekToFraction(double fraction);

  /// Seek to an absolute position.
  Future<void> seekTo(Duration position);

  /// 设置播放倍速（如 0.75 / 1.0 / 1.5 / 2.0）。
  Future<void> setPlaybackSpeed(double speed);

  /// 设置音量，范围 \[0.0, 1.0\]。
  Future<void> setVolume(double volume);

  /// Pause the active backend without disposing it (cast handoff freeze).
  Future<void> pauseForHandoff();

  /// 当前片子的内嵌音轨和字幕轨。播放器不在时为空。
  Future<PlayerEmbeddedTracks> readEmbeddedTracks();

  /// 选中内嵌音轨。失败时调用方保持原勾选。
  Future<bool> selectAudioTrack(String id);

  /// 选中内嵌字幕。`id` 为空时关掉 mpv 字幕轨。
  Future<bool> selectSubtitleTrack(String? id);

  /// mpv `chapter-list`。不是本机播放器或读取失败时为 null。
  Future<String?> readChapterListProperty();
}
