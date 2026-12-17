import 'package:flutter/widgets.dart';

/// player widget dispose 时的 controller 释放路径。
enum MediaPlayerDisposePath { fullDispose }

/// player-scoped teardown 决策。
abstract final class MediaPlayerDisposePolicy {
  static MediaPlayerDisposePath plan() => MediaPlayerDisposePath.fullDispose;
}

/// App lifecycle 对播放器的动作种类。
enum MediaPlayerLifecycleAction {
  /// 无动作。
  none,

  /// iOS platform-view：resumed 时刷新 value 触发控件重绘。
  refreshPlatformViewValue,

  /// 进入后台：pause 活跃后端。
  pausePlayback,
}

/// lifecycle 决策（纯函数，副作用由 State 执行）。
abstract final class MediaPlayerLifecyclePolicy {
  /// resumed + platform-view system surface 时需刷新 value。
  static bool shouldRefreshPlatformViewOnResume({
    required AppLifecycleState state,
    required bool usePlatformViewForSystemPlayer,
  }) {
    return state == AppLifecycleState.resumed && usePlatformViewForSystemPlayer;
  }

  /// paused/inactive 且 [shouldPausePlayback] 为真时 pause。
  ///
  /// [shouldPausePlayback] 通常来自
  /// [MediaPlayerSessionPolicy.shouldPauseOnBackground]。
  static bool shouldPauseOnBackgroundState({
    required AppLifecycleState state,
    required bool shouldPausePlayback,
  }) {
    if (state != AppLifecycleState.paused &&
        state != AppLifecycleState.inactive) {
      return false;
    }
    return shouldPausePlayback;
  }

  /// 一次 lifecycle 事件的动作清单。
  static List<MediaPlayerLifecycleAction> plan({
    required AppLifecycleState state,
    required bool usePlatformViewForSystemPlayer,
    required bool shouldPausePlayback,
  }) {
    final actions = <MediaPlayerLifecycleAction>[];
    if (shouldRefreshPlatformViewOnResume(
      state: state,
      usePlatformViewForSystemPlayer: usePlatformViewForSystemPlayer,
    )) {
      actions.add(MediaPlayerLifecycleAction.refreshPlatformViewValue);
    }
    if (shouldPauseOnBackgroundState(
      state: state,
      shouldPausePlayback: shouldPausePlayback,
    )) {
      actions.add(MediaPlayerLifecycleAction.pausePlayback);
    }
    if (actions.isEmpty) {
      return const [MediaPlayerLifecycleAction.none];
    }
    return actions;
  }

  /// post-frame 内是否执行 platform-view value 刷新（mounted + 未 dispose + 已 init）。
  static bool shouldApplyPlatformViewRefreshInPostFrame({
    required bool mounted,
    required bool isDisposed,
    required bool initialized,
  }) {
    return mounted && !isDisposed && initialized;
  }
}
