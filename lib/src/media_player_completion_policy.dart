/// 播放完成回调是否应触发（防重复 fire）。
abstract final class MediaPlayerCompletionPolicy {
  /// 非 loop 且尚未 fire 时触发一次。
  static bool shouldFireCompletion({
    required bool isLoop,
    required bool alreadyFired,
  }) {
    return !isLoop && !alreadyFired;
  }

  /// media_kit 完成边沿：从非 completed → completed 时标记。
  static bool shouldMarkCompletionOnEdge({
    required bool wasCompleted,
    required bool isCompleted,
  }) {
    return !wasCompleted && isCompleted;
  }
}
