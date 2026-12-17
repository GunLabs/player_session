import 'airplay/local_airplay_http_server.dart';

/// AirPlay 本地 HTTP 服务 + AVPlayer URL future 槽位。
///
/// 与 Widget State 解耦：open 路径准备 URL、dispose 时 stop。
final class MediaPlayerAirPlayLocalSupport {
  MediaPlayerAirPlayLocalSupport({
    required void Function(String message) onLog,
  }) : _server = LocalAirPlayHttpServer(onLog: onLog);

  final LocalAirPlayHttpServer _server;
  Future<String?>? avPlayerUrlFuture;

  Future<String?> startLocalServer(String filePath) {
    return _server.start(filePath);
  }

  Future<void> stop() {
    return _server.stop();
  }

  /// 为 AVPlayer / AirPlay 准备可播放 URL（网络直通，本地起 HTTP）。
  Future<String?> prepareAvPlayerUrl({
    required String sourcePath,
    required bool isNetwork,
  }) {
    final Future<String?> future = isNetwork
        ? Future<String?>.value(sourcePath)
        : startLocalServer(sourcePath);
    avPlayerUrlFuture = future;
    return future;
  }

  /// build 路径：复用已有 future，否则新建。
  Future<String?> ensureAvPlayerUrl({
    required String sourcePath,
    required bool isNetwork,
  }) {
    final Future<String?>? existing = avPlayerUrlFuture;
    if (existing != null) {
      return existing;
    }
    return prepareAvPlayerUrl(sourcePath: sourcePath, isNetwork: isNetwork);
  }

  void clearUrlFuture() {
    avPlayerUrlFuture = null;
  }

  Future<void> dispose() async {
    clearUrlFuture();
    await stop();
  }
}
