/// 控件可见性更新门闩（State 注入 mounted / disposed / playing）。
abstract final class MediaPlayerControlsVisibilityPolicy {
  static bool canUpdate({
    required bool mounted,
    required bool isDisposed,
  }) {
    return mounted && !isDisposed;
  }

  /// 自动隐藏：仅在播放中且可更新时。
  static bool shouldScheduleHide({
    required bool mounted,
    required bool isDisposed,
    required bool playing,
  }) {
    return canUpdate(mounted: mounted, isDisposed: isDisposed) && playing;
  }

  /// 点击切换：当前可见 → hide，否则 temporarily show。
  static bool shouldHideOnToggle({required bool currentlyVisible}) {
    return currentlyVisible;
  }
}
