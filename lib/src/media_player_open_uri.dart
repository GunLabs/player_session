import 'media_player_system_opener.dart';

/// 播放源路径到 media_kit 可打开 URI 的转换。
abstract final class PlayerOpenUri {
  /// 是否为 http(s) 网络地址。
  static bool isNetwork(String path) =>
      MediaPlayerSystemOpener.isNetworkPath(path);

  /// 网络地址保持原串；其它路径转成 file URI。
  static String mediaUri(String path) {
    if (isNetwork(path)) return path;
    return Uri.file(path).toString();
  }

  /// 日志里的源。网络地址只留 scheme 和 host，本地路径原样返回。
  static String logLabel(String path) {
    if (!isNetwork(path)) return path;
    final Uri uri = Uri.parse(path);
    return '${uri.scheme}://${uri.host}';
  }
}
