/// PlayerSession initState / open 准备决策（#6）。
abstract final class MediaPlayerInitPolicy {
  /// 是否挂载 AirPlay 路由观察（仅 iOS）。
  static bool shouldAttachAirPlayRoute({required bool isIOS}) => isIOS;

  /// AirPlay 设备名变化是否 setState。
  static bool shouldSetStateOnAirPlayDeviceChange({required bool mounted}) {
    return mounted;
  }

  /// platform-view open 后是否 setState。
  static bool shouldSetStateAfterPlatformViewOpen({required bool mounted}) {
    return mounted;
  }
}
