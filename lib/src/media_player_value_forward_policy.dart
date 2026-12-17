/// onValueChanged 转发决策（#6）。
abstract final class MediaPlayerValueForwardPolicy {
  /// disposed 或无 callback 时不转发。
  static bool shouldForward({
    required bool isDisposed,
    required bool hasCallback,
  }) {
    return !isDisposed && hasCallback;
  }

  /// microtask 内再次校验。
  static bool shouldDeliverInMicrotask({required bool isDisposed}) {
    return !isDisposed;
  }
}
