import 'media_player_widget_policy.dart';

/// didUpdateWidget 动作。
enum MediaPlayerWidgetUpdateAction {
  reloadSource,
  updateLoopMode,
  rebindController,
}

/// 一次 didUpdateWidget 的动作清单（#6 / D-11）。
abstract final class MediaPlayerWidgetUpdatePlan {
  static List<MediaPlayerWidgetUpdateAction> plan({
    required String previousPath,
    required String nextPath,
    required bool previousLoop,
    required bool nextLoop,
    required Object? previousController,
    required Object? nextController,
  }) {
    final actions = <MediaPlayerWidgetUpdateAction>[];
    if (MediaPlayerWidgetPolicy.shouldReloadSource(
      previousPath: previousPath,
      nextPath: nextPath,
    )) {
      actions.add(MediaPlayerWidgetUpdateAction.reloadSource);
    }
    if (MediaPlayerWidgetPolicy.shouldUpdateLoopMode(
      previousLoop: previousLoop,
      nextLoop: nextLoop,
    )) {
      actions.add(MediaPlayerWidgetUpdateAction.updateLoopMode);
    }
    if (MediaPlayerWidgetPolicy.shouldRebindController(
      previousController: previousController,
      nextController: nextController,
    )) {
      actions.add(MediaPlayerWidgetUpdateAction.rebindController);
    }
    return actions;
  }
}
