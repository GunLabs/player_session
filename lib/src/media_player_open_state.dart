import 'backend/media_backend_selector.dart';
import 'media_player_session.dart';

/// open plan → State 标志位写入（无 IO）。
abstract final class MediaPlayerOpenState {
  /// 将 [plan] 的 backend / platform-view / av-player 标志写入回调。
  static void applyPlanFlags(
    MediaPlayerOpenPlan plan, {
    required void Function(MediaPlayerBackend backend) setBackend,
    required void Function(bool usePlatformView) setUsePlatformView,
    required void Function(bool useAvPlayerView) setUseAvPlayerView,
  }) {
    setBackend(plan.backend);
    setUsePlatformView(plan.usePlatformViewForSystemPlayer);
    setUseAvPlayerView(plan.useAvPlayerView);
  }
}
