/// PlayerSession Widget 更新 / open 准备的纯决策。
abstract final class MediaPlayerWidgetPolicy {
  /// source 变化 → 重新 open。
  static bool shouldReloadSource({
    required String previousPath,
    required String nextPath,
  }) {
    return previousPath != nextPath;
  }

  /// loop 变化 → setLoopMode。
  static bool shouldUpdateLoopMode({
    required bool previousLoop,
    required bool nextLoop,
  }) {
    return previousLoop != nextLoop;
  }

  /// 外部 controller 引用变化 → detach/attach。
  static bool shouldRebindController({
    required Object? previousController,
    required Object? nextController,
  }) {
    return !identical(previousController, nextController);
  }

  /// open 前重置 UI 控件可见性（默认显示）。
  static bool shouldShowControlsOnOpen() => true;

  /// open 时清除 completion 已触发标记。
  static bool shouldClearCompletionFiredOnOpen() => true;
}
