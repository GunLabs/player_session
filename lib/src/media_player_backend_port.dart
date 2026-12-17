import 'media_player_session.dart';

/// 播放后端 open IO 端口（D-11）。
///
/// [PlayerSession] State 实现本 port；[MediaPlayerOpenRunner] 按
/// [MediaPlayerOpenPlan] 调用，避免 open 控制流埋在 1300 行 State 中部。
abstract interface class MediaPlayerBackendOpenPort {
  /// 切换 backend 前释放旧 controller / subscription。
  Future<void> disposeControllers();

  /// 系统 AVPlayer 标准路径。
  Future<void> initializeSystem(String path);

  /// 系统 platform view / FlutterAVPlayerView 路径。
  Future<void> initializeSystemPlatformView();

  /// media_kit 路径。
  Future<void> initializeMediaKit(String path);

  /// 为 AVPlayer view 准备网络 URL 或本地 HTTP server。
  Future<void> prepareAvPlayerUrl({
    required String sourcePath,
    required bool isNetwork,
  });
}

/// 按 [MediaPlayerOpenPlan] 执行 open IO（可单测 runner 分支，port 注入 fake）。
final class MediaPlayerOpenRunner {
  const MediaPlayerOpenRunner(this.port);

  final MediaPlayerBackendOpenPort port;

  /// 执行 open plan。系统失败时调用 [onSystemFailure] 再跑 fallback plan。
  Future<void> run(
    MediaPlayerOpenPlan plan, {
    required Future<MediaPlayerOpenPlan> Function(
      Object error,
      StackTrace stackTrace,
    )
    onSystemFailure,
  }) async {
    if (plan.disposePreviousControllers) {
      await port.disposeControllers();
    }

    if (plan.useAvPlayerView) {
      await port.prepareAvPlayerUrl(
        sourcePath: plan.sourcePath,
        isNetwork: MediaPlayerSessionOpenPolicy.isNetworkSource(plan.sourcePath),
      );
    }

    switch (plan.primaryAction) {
      case MediaPlayerOpenPrimaryAction.initializeSystemPlatformView:
        try {
          await port.initializeSystemPlatformView();
          return;
        } catch (error, stackTrace) {
          final MediaPlayerOpenPlan fallback = await onSystemFailure(
            error,
            stackTrace,
          );
          await _runMediaKit(fallback);
          return;
        }
      case MediaPlayerOpenPrimaryAction.initializeSystem:
        try {
          await port.initializeSystem(plan.sourcePath);
          return;
        } catch (error, stackTrace) {
          final MediaPlayerOpenPlan fallback = await onSystemFailure(
            error,
            stackTrace,
          );
          await _runMediaKit(fallback);
          return;
        }
      case MediaPlayerOpenPrimaryAction.initializeMediaKit:
        await port.initializeMediaKit(plan.sourcePath);
    }
  }

  Future<void> _runMediaKit(MediaPlayerOpenPlan plan) async {
    if (plan.disposePreviousControllers) {
      await port.disposeControllers();
    }
    await port.initializeMediaKit(plan.sourcePath);
  }
}
