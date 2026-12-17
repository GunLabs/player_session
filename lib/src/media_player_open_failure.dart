import 'media_player_value.dart';

/// 网络源最终打开失败时写入 [PlayerValue]。
abstract final class MediaPlayerOpenFailure {
  /// 保留进度，关掉缓冲中状态，并标成打开失败。
  static PlayerValue mark(PlayerValue current) {
    return current.copyWith(openFailed: true, buffering: false);
  }

  /// 引擎 error 只在当前这一代、网络地址、尚未 initialized 时标失败。
  ///
  /// 本地路径不标。已经打开的播放后续出错也不标，避免盖住画面。
  static PlayerValue applyEngineError({
    required PlayerValue current,
    required bool generationCurrent,
    required bool isNetwork,
  }) {
    if (!generationCurrent || !isNetwork || current.initialized) {
      return current;
    }
    return mark(current);
  }

  /// 时长已知后视为已打开，并清掉失败句。时长仍未知时保留失败标记。
  static PlayerValue applyKnownDuration({
    required PlayerValue current,
    required Duration duration,
  }) {
    final bool initialized = duration > Duration.zero || current.initialized;
    return current.copyWith(
      duration: duration,
      initialized: initialized,
      openFailed: initialized ? false : current.openFailed,
    );
  }
}
