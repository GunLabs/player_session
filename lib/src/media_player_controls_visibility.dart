import 'dart:async';

/// 播放器控件显隐 + 自动隐藏计时（无 Widget）。
///
/// kit State 注入 [canUpdate] / [onShow] / [onHide]；本 module 持有 timer 与 visible。
final class MediaPlayerControlsVisibility {
  MediaPlayerControlsVisibility({
    this.hideDelay = const Duration(seconds: 3),
  });

  final Duration hideDelay;
  Timer? _hideTimer;
  bool visible = true;

  void dispose() {
    _hideTimer?.cancel();
    _hideTimer = null;
  }

  void cancelHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = null;
  }

  /// 播放中：延迟后若仍 [shouldHide] 则隐藏。
  void scheduleHide({
    required bool Function() shouldHide,
    required void Function() hide,
  }) {
    _hideTimer?.cancel();
    _hideTimer = Timer(hideDelay, () {
      if (shouldHide()) {
        hide();
      }
    });
  }

  /// 保持可见并取消自动隐藏。
  void keepVisible({
    required bool Function() canUpdate,
    required void Function() onShow,
  }) {
    _hideTimer?.cancel();
    if (!canUpdate()) return;
    if (!visible) {
      visible = true;
      onShow();
    }
  }

  /// 显示；若 [isPlaying] 则再 schedule hide。
  void temporarilyShow({
    required bool Function() canUpdate,
    required bool isPlaying,
    required void Function() onShow,
    required void Function() scheduleAutoHide,
  }) {
    if (!canUpdate()) return;
    keepVisible(canUpdate: canUpdate, onShow: onShow);
    if (isPlaying) {
      scheduleAutoHide();
    }
  }

  void hide({
    required bool Function() canUpdate,
    required void Function() onHide,
  }) {
    _hideTimer?.cancel();
    if (!canUpdate()) return;
    if (visible) {
      visible = false;
      onHide();
    }
  }
}
