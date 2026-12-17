import 'dart:async';
import 'dart:typed_data';

typedef ThumbnailCaptureResult = ({int? timeMs, Uint8List? bytes});

abstract interface class ThumbnailCapturePlayer {
  /// Seek 到目标采样点，并返回 position stream 确认的有效采样点。
  ///
  /// 返回 null 表示在安全超时内无法确认，调用方不得使用未确认的帧。
  Future<Duration?> seek(Duration position);

  /// 返回 fallback 播放窗口结束后使用的有效采样点。
  ///
  /// 这是与截图绑定的采样语义，不是截图完成后读取的播放器 PTS。
  Future<Duration?> effectiveFallbackSampleTime({
    required Duration from,
    required Duration elapsed,
  });

  /// 在指定采样语义下执行截图，并把该采样点与字节一起返回。
  ///
  /// media_kit 没有把截图和 PTS 作为原子操作暴露，因此 timeMs 表示
  /// 请求/回退采用的 effective sample time，不冒充图像的真实 PTS。
  Future<ThumbnailCaptureResult> captureFrame({required Duration sampleTime});

  Future<void> play();

  Future<void> pause();
}

/// 将 seek 请求与播放器 position stream 的确认结果绑定。
final class ThumbnailSeekConfirmation {
  const ThumbnailSeekConfirmation._();

  static const defaultTimeout = Duration(seconds: 2);
  static const confirmationTolerance = Duration(milliseconds: 50);

  static Future<Duration?> seekAndConfirm({
    required Stream<Duration> positions,
    required Duration target,
    required Future<void> Function(Duration position) seek,
    Duration timeout = defaultTimeout,
    Duration tolerance = confirmationTolerance,
  }) {
    final completer = Completer<Duration?>();
    StreamSubscription<Duration>? subscription;
    var seekSucceeded = false;
    Timer? timeoutTimer;
    var completed = false;

    void complete(Duration? value) {
      if (completed) return;
      completed = true;
      timeoutTimer?.cancel();
      unawaited(subscription?.cancel() ?? Future<void>.value());
      completer.complete(value);
    }

    timeoutTimer = Timer(timeout, () => complete(null));
    subscription = positions.listen((position) {
      final difference = position - target;
      if (difference.abs() <= tolerance) {
        if (seekSucceeded) {
          complete(position);
        }
      }
    }, onError: (_, __) => complete(null));
    if (completed) {
      unawaited(subscription.cancel());
    }

    // 先让订阅建立后的旧 position 事件排空，再发起 seek；只有 seek Future
    // 完成之后收到的新事件才能作为本次 seek 的确认，避免误采纳 seek 前的旧帧。
    unawaited(() async {
      await Future<void>.delayed(Duration.zero);
      if (completed) return;
      try {
        await seek(target);
        seekSucceeded = true;
      } catch (_) {
        complete(null);
      }
    }());
    return completer.future;
  }
}

final class ThumbnailFrameCapture {
  ThumbnailFrameCapture._();

  static const _fallbackDelay = Duration(milliseconds: 250);

  static Future<ThumbnailCaptureResult> capture({
    required ThumbnailCapturePlayer player,
    required Duration requestedTime,
    Future<void> Function(Duration delay)? delay,
  }) async {
    final wait = delay ?? (duration) => Future<void>.delayed(duration);
    var sampleTime = _nonNegative(requestedTime);
    if (sampleTime > Duration.zero) {
      final confirmedSampleTime = await player.seek(sampleTime);
      if (confirmedSampleTime == null) {
        return (timeMs: null, bytes: null);
      }
      sampleTime = _nonNegative(confirmedSampleTime);
    }
    await wait(const Duration(milliseconds: 250));

    var result = await player.captureFrame(sampleTime: sampleTime);
    if (result.bytes == null || result.bytes!.isEmpty) {
      await player.play();
      await wait(_fallbackDelay);
      await player.pause();
      final fallbackSampleTime = await player.effectiveFallbackSampleTime(
        from: sampleTime,
        elapsed: _fallbackDelay,
      );
      if (fallbackSampleTime == null) {
        return (timeMs: null, bytes: null);
      }
      final effectiveFallbackSampleTime = _nonNegative(fallbackSampleTime);
      result = await player.captureFrame(
        sampleTime: effectiveFallbackSampleTime,
      );
      sampleTime = effectiveFallbackSampleTime;
    }

    if (result.bytes == null || result.bytes!.isEmpty) {
      return (timeMs: null, bytes: null);
    }
    return (timeMs: sampleTime.inMilliseconds, bytes: result.bytes);
  }

  static Duration _nonNegative(Duration value) {
    return value.isNegative ? Duration.zero : value;
  }
}
