import 'package:flutter/services.dart';

import 'native_capability_contract.dart';

/// 系统投屏会话 open 请求参数。
///
/// 宿主在 handoff 时把本地播放进度与音量同步到系统投屏后端。
class SystemCastOpenRequest {
  const SystemCastOpenRequest({
    required this.url,
    required this.positionMs,
    required this.rate,
    required this.volume,
  });

  final String url;
  final int positionMs;
  final double rate;
  final double volume;

  Map<String, Object?> toMap() => {
    'url': url,
    'positionMs': positionMs,
    'rate': rate,
    'volume': volume,
  };
}

/// 系统投屏会话 facade — 通过 MethodChannel 与原生系统播放器通信。
///
/// channel 名固定为 `media_player_kit/system_cast`；测试可注入自定义 channel。
class SystemCastSession {
  SystemCastSession({MethodChannel? channel})
    : _channel =
          channel ??
          const MethodChannel(MediaPlayerKitNativeChannels.systemCast);

  final MethodChannel _channel;

  /// 打开系统投屏会话并同步初始状态。
  Future<void> open(SystemCastOpenRequest request) async {
    await _channel.invokeMethod<void>(
      MediaPlayerKitNativeMethods.systemCastOpen,
      request.toMap(),
    );
  }

  /// 读取系统播放器当前进度（毫秒）。不可用时返回 null。
  Future<int?> getPositionMs() async {
    final result = await _channel.invokeMethod<Object?>(
      MediaPlayerKitNativeMethods.systemCastGetPositionMs,
    );
    if (result is int) return result;
    if (result is num) return result.toInt();
    return null;
  }

  /// 设置系统播放速率。
  Future<void> setRate(double rate) async {
    await _channel.invokeMethod<void>(
      MediaPlayerKitNativeMethods.systemCastSetRate,
      rate,
    );
  }

  /// 设置系统播放音量（0.0–1.0）。
  Future<void> setVolume(double volume) async {
    await _channel.invokeMethod<void>(
      MediaPlayerKitNativeMethods.systemCastSetVolume,
      volume,
    );
  }

  /// 拆除系统投屏会话。
  Future<void> teardown() async {
    await _channel.invokeMethod<void>(
      MediaPlayerKitNativeMethods.systemCastTeardown,
    );
  }

  /// macOS：原生弹出系统 AirPlay 路由菜单（绑定当前 cast AVPlayer）。
  ///
  /// 不依赖 Flutter PlatformView；用于避免内嵌 picker 设备列表为空。
  ///
  /// [anchor] 为 Flutter 逻辑坐标（相对窗口内容区，原点左上）：
  /// `{x, y, width, height}`，菜单锚在该矩形中心附近。
  Future<void> showRoutePicker({
    double? x,
    double? y,
    double? width,
    double? height,
  }) async {
    final Map<String, Object?>? anchor;
    if (x != null && y != null) {
      anchor = <String, Object?>{
        'x': x,
        'y': y,
        'width': width ?? 44.0,
        'height': height ?? 44.0,
      };
    } else {
      anchor = null;
    }
    await _channel.invokeMethod<void>(
      MediaPlayerKitNativeMethods.systemCastShowRoutePicker,
      anchor,
    );
  }

  /// 当前是否已有活跃的系统 cast player。
  Future<bool> hasActivePlayer() async {
    final result = await _channel.invokeMethod<Object?>(
      MediaPlayerKitNativeMethods.systemCastHasActivePlayer,
    );
    return result == true;
  }
}
