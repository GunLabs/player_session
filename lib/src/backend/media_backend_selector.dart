import 'package:path/path.dart' as p;

import '../media_player_open_uri.dart';

/// 播放后端类型（系统 AVPlayer vs media_kit）。
enum MediaPlayerBackend {
  /// Apple 系统播放器（iOS/macOS AVPlayer 路径）。
  system,

  /// media_kit 跨平台后端。
  mediaKit,
}

/// 根据平台与源路径选择播放后端。
///
/// 纯 Dart、无 IO；供 [PlayerSession] 与单测共用，避免选择逻辑埋在 widget State 内。
class MediaBackendSelector {
  const MediaBackendSelector();

  /// iOS 上可由系统 AVPlayer 友好播放的扩展名（小写、无点号）。
  static const Set<String> iosNativeFriendlyExtensions = <String>{
    'mp4',
    'mov',
    'm4v',
    'm3u8',
  };

  /// 选择后端。[isIOS] 由调用方注入，便于单测。
  MediaPlayerBackend select({required String sourcePath, required bool isIOS}) {
    if (isIOS && isIosNativeFriendly(sourcePath)) {
      return MediaPlayerBackend.system;
    }
    return MediaPlayerBackend.mediaKit;
  }

  /// 路径扩展名是否适合 iOS 系统后端。
  ///
  /// http(s) 只看路径本身，查询串和片段不参与。
  bool isIosNativeFriendly(String path) {
    final String ext = p
        .extension(_pathForExtension(path))
        .toLowerCase()
        .replaceFirst('.', '');
    return iosNativeFriendlyExtensions.contains(ext);
  }

  String _pathForExtension(String path) {
    if (!PlayerOpenUri.isNetwork(path)) return path;
    return Uri.parse(path).path;
  }
}
