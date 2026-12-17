import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'native_capability_contract.dart';

/// Listens to AirPlay route changes from the host platform and exposes the
/// current external device name (if any).
class AirPlayRouteObserver {
  AirPlayRouteObserver._();

  static final AirPlayRouteObserver instance = AirPlayRouteObserver._();

  static const MethodChannel _methodChannel = MethodChannel(
    MediaPlayerKitNativeChannels.airPlay,
  );
  static const EventChannel _eventChannel = EventChannel(
    MediaPlayerKitNativeChannels.airPlayEvents,
  );

  final ValueNotifier<String?> deviceName = ValueNotifier<String?>(null);

  StreamSubscription<dynamic>? _subscription;
  bool _initialized = false;

  /// Starts listening to native AirPlay route updates (iOS and macOS).
  void ensureInitialized() {
    if (_initialized) {
      return;
    }
    _initialized = true;
    if (!Platform.isIOS && !Platform.isMacOS) {
      return;
    }
    _subscription = _eventChannel.receiveBroadcastStream().listen((
      dynamic event,
    ) {
      // 原生侧未投屏发空字符串；nil 会结束 EventChannel，不能当断开信号。
      deviceName.value = _normalize(event);
    }, onError: (_) {});
    _refreshCurrentRoute();
  }

  Future<void> _refreshCurrentRoute() async {
    try {
      final String? raw = await _methodChannel.invokeMethod<String>(
        MediaPlayerKitNativeMethods.airPlayGetCurrentRouteName,
      );
      deviceName.value = _normalize(raw);
    } catch (_) {
      // Host app may not implement the method channel; silently ignore.
    }
  }

  String? _normalize(dynamic value) {
    if (value is String) {
      final String trimmed = value.trim();
      if (trimmed.isNotEmpty) {
        return trimmed;
      }
    }
    return null;
  }

  /// Call when disposing the entire app to stop receiving native updates.
  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }
}
