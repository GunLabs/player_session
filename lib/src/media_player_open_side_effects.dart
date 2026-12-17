/// open 成功后的 UI 副作用决策（无 Widget / controller）。
abstract final class MediaPlayerOpenSideEffects {
  /// autoPlay 时临时展示控件并启动 hide 计时。
  static bool shouldTemporarilyShowControls({required bool autoPlay}) {
    return autoPlay;
  }

  /// media_kit open 路径清除 AirPlay available 标志。
  static bool shouldClearAirPlayAvailableOnMediaKitOpen() => true;

  /// 未挂载时应 dispose 刚打开的 media_kit player。
  static bool shouldDisposeOpenedPlayerIfUnmounted({required bool mounted}) {
    return !mounted;
  }

  /// system open 后是否 setState（需 mounted）。
  static bool shouldSetStateAfterSystemOpen({required bool mounted}) {
    return mounted;
  }

  /// media_kit open 成功后是否 setState（需 mounted）。
  static bool shouldSetStateAfterMediaKitOpen({required bool mounted}) {
    return mounted;
  }
}
