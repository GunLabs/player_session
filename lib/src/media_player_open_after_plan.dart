/// media_kit open 成功后的 host 动作（#6 / D-11）。
enum MediaPlayerOpenAfterAction {
  /// unmounted：dispose 刚打开的 player 并返回。
  disposeOpenedAndReturn,

  /// attach + 可选 show controls + setState。
  attachAndPresent,
}

/// open 成功后的呈现决策。
abstract final class MediaPlayerOpenAfterPlan {
  /// [shouldDisposeIfUnmounted] 通常来自
  /// [MediaPlayerOpenSideEffects.shouldDisposeOpenedPlayerIfUnmounted]。
  static MediaPlayerOpenAfterAction plan({
    required bool shouldDisposeIfUnmounted,
  }) {
    return shouldDisposeIfUnmounted
        ? MediaPlayerOpenAfterAction.disposeOpenedAndReturn
        : MediaPlayerOpenAfterAction.attachAndPresent;
  }

  /// attach 后是否 temporarily show controls。
  static bool shouldShowControls({required bool autoPlay}) => autoPlay;

  /// attach 后是否 setState。
  static bool shouldSetState({required bool mounted}) => mounted;
}
