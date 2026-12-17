import 'dart:io';

import 'package:http_server/http_server.dart';
import 'package:path/path.dart' as p;

/// AirPlay 中继用本机 HTTP 静态文件服务。
///
/// 从 [PlayerSession] State 外提，便于单测 IP 规则与生命周期。
class LocalAirPlayHttpServer {
  LocalAirPlayHttpServer({this.onLog});

  final void Function(String message)? onLog;

  HttpServer? _server;

  bool get isRunning => _server != null;

  /// 启动服务并返回可被同网段设备访问的 URL；失败返回 null。
  Future<String?> start(String filePath) async {
    await stop();
    try {
      final HttpServer server = await HttpServer.bind(
        InternetAddress.anyIPv4,
        0,
      );
      _server = server;

      final VirtualDirectory staticFiles = VirtualDirectory(
        p.dirname(filePath),
      );
      staticFiles.allowDirectoryListing = false;
      server.listen((HttpRequest request) {
        staticFiles.serveRequest(request);
      });

      final String? ip = await resolveNetworkIp();
      if (ip == null) {
        _emit('Failed to resolve a valid network IP for AirPlay.');
        await stop();
        return null;
      }

      final int port = server.port;
      final String encoded = Uri.encodeComponent(p.basename(filePath));
      final String url = 'http://$ip:$port/$encoded';
      _emit('Local HTTP server started for AirPlay: $url');
      return url;
    } catch (e) {
      _emit('Failed to start local server: $e');
      return null;
    }
  }

  Future<void> stop() async {
    final HttpServer? server = _server;
    _server = null;
    if (server != null) {
      await server.close(force: true);
      _emit('Local HTTP server stopped');
    }
  }

  /// RFC1918 私网地址判断（纯函数，供单测）。
  static bool isPrivateIp(String ip) {
    final List<String> parts = ip.split('.');
    if (parts.length != 4) return false;
    final int first = int.tryParse(parts[0]) ?? 0;
    final int second = int.tryParse(parts[1]) ?? 0;

    if (first == 10) return true;
    if (first == 172 && second >= 16 && second <= 31) return true;
    if (first == 192 && second == 168) return true;
    return false;
  }

  /// 解析可用于 AirPlay 中继的局域网 IPv4。
  Future<String?> resolveNetworkIp() async {
    try {
      final List<NetworkInterface> interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: false,
      );

      // 1. 优先 en0（iOS Wi-Fi）
      for (final NetworkInterface interface in interfaces) {
        if (interface.name == 'en0') {
          for (final InternetAddress addr in interface.addresses) {
            if (!addr.isLoopback && isPrivateIp(addr.address)) {
              return addr.address;
            }
          }
        }
      }

      // 2. 其它非 VPN 接口上的私网地址
      for (final NetworkInterface interface in interfaces) {
        final String name = interface.name.toLowerCase();
        if (name.contains('tun') ||
            name.contains('tap') ||
            name.contains('ppp') ||
            name.contains('ipsec') ||
            name.contains('utun')) {
          continue;
        }

        for (final InternetAddress addr in interface.addresses) {
          if (!addr.isLoopback && isPrivateIp(addr.address)) {
            return addr.address;
          }
        }
      }

      // 3. 回退：en0 任意非 loopback
      for (final NetworkInterface interface in interfaces) {
        if (interface.name == 'en0') {
          for (final InternetAddress addr in interface.addresses) {
            if (!addr.isLoopback) return addr.address;
          }
        }
      }
    } catch (e) {
      _emit('Error getting network IP: $e');
    }
    return null;
  }

  void _emit(String message) {
    onLog?.call(message);
  }
}
