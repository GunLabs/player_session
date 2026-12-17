import 'backend/media_backend_selector.dart';
import 'media_player_value.dart';

/// 视频层 build 决策（无 Widget / controller 所有权）。
abstract final class MediaPlayerSurfacePolicy {
  /// iOS AVPlayerView 专用路径（enableAvPlayerView 且 iOS）。
  static bool shouldUseAvPlayerView({
    required bool useAvPlayerView,
    required bool isIOS,
  }) {
    return useAvPlayerView && isIOS;
  }

  /// 源路径是否视为网络 URL。
  static bool isNetworkSource(String sourcePath) {
    final Uri? uri = Uri.tryParse(sourcePath);
    return uri != null && (uri.isScheme('http') || uri.isScheme('https'));
  }

  /// 当前后端是否已有可绘 surface。
  static bool isSurfaceReady({
    required MediaPlayerBackend? backend,
    required bool hasSystemController,
    required bool hasMediaKitPlayer,
    required bool hasMediaKitVideo,
  }) {
    if (backend == MediaPlayerBackend.system) {
      return hasSystemController;
    }
    return hasMediaKitPlayer && hasMediaKitVideo;
  }

  /// platform-view 占位初始 value（尚未有真实 duration）。
  static PlayerValue platformViewInitialValue({required bool autoPlay}) {
    return PlayerValue.uninitialized.copyWith(
      initialized: true,
      playing: autoPlay,
      buffering: false,
      duration: Duration.zero,
      position: Duration.zero,
    );
  }

  /// system 后端打开后是否标 AirPlay available（仅 iOS）。
  static bool airPlayAvailableAfterSystemOpen({required bool isIOS}) => isIOS;
}
