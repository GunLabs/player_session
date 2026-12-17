import 'package:flutter/foundation.dart';

import 'airplay_route_observer.dart';

/// AirPlay 路由观察绑定（deviceName 监听）。
///
/// 与 Widget State 解耦：attach/detach 生命周期；device 变更回调由 host 注入。
final class PlayerAirPlayRouteBinding {
  String? deviceName;
  VoidCallback? _listener;

  bool get isAttached => _listener != null;

  /// 初始化观察者并监听 deviceName；[onDeviceChanged] 仅在名称变化时调用。
  void attach({
    required bool Function() isMounted,
    required void Function(String? next) onDeviceChanged,
    required void Function(String message) log,
  }) {
    detach();
    AirPlayRouteObserver.instance.ensureInitialized();
    deviceName = AirPlayRouteObserver.instance.deviceName.value;
    _listener = () {
      if (!isMounted()) return;
      final String? next = AirPlayRouteObserver.instance.deviceName.value;
      if (next != deviceName) {
        log('deviceName changed: $deviceName -> $next');
        deviceName = next;
        onDeviceChanged(next);
      }
    };
    AirPlayRouteObserver.instance.deviceName.addListener(_listener!);
  }

  void detach() {
    if (_listener != null) {
      AirPlayRouteObserver.instance.deviceName.removeListener(_listener!);
      _listener = null;
    }
  }
}
