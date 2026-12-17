import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_thumbnail_capture.dart';

void main() {
  test('等待 position stream 达到目标后返回确认的 seek sample', () async {
    final positions = StreamController<Duration>();
    final seekStarted = Completer<void>();
    final resultFuture = ThumbnailSeekConfirmation.seekAndConfirm(
      positions: positions.stream,
      target: const Duration(seconds: 1),
      seek: (position) async {
        expect(position, const Duration(seconds: 1));
        seekStarted.complete();
      },
      timeout: const Duration(milliseconds: 100),
    );

    await seekStarted.future;
    positions.add(const Duration(milliseconds: 750));
    await Future<void>.delayed(Duration.zero);
    var completed = false;
    resultFuture.then((_) => completed = true);
    await Future<void>.delayed(Duration.zero);
    expect(completed, isFalse);
    positions.add(const Duration(seconds: 1));

    expect(await resultFuture, const Duration(seconds: 1));
    await positions.close();
  });

  test('慢 seek 在超时前达到目标时返回最后确认的 position', () async {
    final positions = StreamController<Duration>();
    final resultFuture = ThumbnailSeekConfirmation.seekAndConfirm(
      positions: positions.stream,
      target: const Duration(seconds: 1),
      seek: (_) async {},
      timeout: const Duration(milliseconds: 100),
    );

    positions.add(const Duration(milliseconds: 250));
    await Future<void>.delayed(Duration.zero);
    positions.add(const Duration(milliseconds: 800));
    await Future<void>.delayed(Duration.zero);
    positions.add(const Duration(seconds: 1));

    expect(await resultFuture, const Duration(seconds: 1));
    await positions.close();
  });

  test('seek 未在超时内确认时 fail-safe 返回 null', () async {
    final positions = StreamController<Duration>();
    final result = await ThumbnailSeekConfirmation.seekAndConfirm(
      positions: positions.stream,
      target: const Duration(seconds: 1),
      seek: (_) async {},
      timeout: const Duration(milliseconds: 1),
    );

    expect(result, isNull);
    await positions.close();
  });

  test('seek 前的旧 position 事件不会被当成本次确认', () async {
    final positions = StreamController<Duration>();
    final seekStarted = Completer<void>();
    final seekFuture = ThumbnailSeekConfirmation.seekAndConfirm(
      positions: positions.stream,
      target: const Duration(seconds: 1),
      seek: (_) async {
        seekStarted.complete();
        await Future<void>.delayed(Duration.zero);
      },
      timeout: const Duration(milliseconds: 100),
    );

    positions.add(const Duration(seconds: 1));
    await seekStarted.future;
    await Future<void>.delayed(Duration.zero);
    var completed = false;
    seekFuture.then((_) => completed = true);
    await Future<void>.delayed(Duration.zero);
    expect(completed, isFalse);

    positions.add(const Duration(seconds: 1));
    expect(await seekFuture, const Duration(seconds: 1));
    await positions.close();
  });

  test('seek 操作失败时不接受 seek 失败前到达的 position', () async {
    final positions = StreamController<Duration>();
    final result = await ThumbnailSeekConfirmation.seekAndConfirm(
      positions: positions.stream,
      target: const Duration(seconds: 1),
      seek: (_) async {
        await Future<void>.delayed(Duration.zero);
        positions.add(const Duration(seconds: 1));
        await Future<void>.delayed(Duration.zero);
        throw StateError('seek failed');
      },
      timeout: const Duration(milliseconds: 100),
    );

    expect(result, isNull);
    await positions.close();
  });

  test('position stream 出错时不等待挂起的 seek Future', () async {
    final positions = StreamController<Duration>();
    final seekNeverCompletes = Completer<void>();
    final resultFuture = ThumbnailSeekConfirmation.seekAndConfirm(
      positions: positions.stream,
      target: const Duration(seconds: 1),
      seek: (_) => seekNeverCompletes.future,
      timeout: const Duration(milliseconds: 100),
    );

    positions.addError(StateError('position stream failed'));

    expect(
      await resultFuture.timeout(const Duration(milliseconds: 20)),
      isNull,
    );
    await positions.close();
  });

  test('短视频 seek 被播放器钳制时使用 effective sample time', () async {
    final player = _FakeThumbnailPlayer(
      seekPosition: const Duration(milliseconds: 750),
      screenshotBytes: Uint8List.fromList(const [7, 5, 0]),
    );

    final result = await ThumbnailFrameCapture.capture(
      player: player,
      requestedTime: const Duration(seconds: 1),
      delay: (_) async {},
    );

    expect(result.bytes, equals(const [7, 5, 0]));
    expect(result.timeMs, 750);
    expect(player.sampleTimes, [const Duration(milliseconds: 750)]);
  });

  test('截图完成后的 position 事件不改变绑定的 sample time', () async {
    final player = _FakeThumbnailPlayer(
      seekPosition: const Duration(milliseconds: 750),
      positionAfterScreenshot: const Duration(seconds: 1),
      screenshotBytes: Uint8List.fromList(const [7, 5, 0]),
    );

    final result = await ThumbnailFrameCapture.capture(
      player: player,
      requestedTime: const Duration(seconds: 1),
      delay: (_) async {},
    );

    expect(result.bytes, equals(const [7, 5, 0]));
    expect(result.timeMs, 750);
    expect(player.sampleTimes, [const Duration(milliseconds: 750)]);
  });

  test('capture result 的时间由同一采样语义绑定，不采纳实现外部时间', () async {
    final player = _FakeThumbnailPlayer(
      seekPosition: const Duration(milliseconds: 750),
      reportedTimeMs: 9999,
      screenshotBytes: Uint8List.fromList(const [7, 5, 0]),
    );

    final result = await ThumbnailFrameCapture.capture(
      player: player,
      requestedTime: const Duration(seconds: 1),
      delay: (_) async {},
    );

    expect(result.bytes, equals(const [7, 5, 0]));
    expect(result.timeMs, 750);
  });

  test('首次截图失败后 fallback 播放并暂停，使用 fallback sample time', () async {
    final player = _FakeThumbnailPlayer(
      seekPosition: const Duration(seconds: 1),
      fallbackPosition: const Duration(milliseconds: 1250),
      positionAfterScreenshot: const Duration(milliseconds: 1500),
      screenshotBytes: Uint8List.fromList(const [1, 2, 5]),
      failFirstScreenshot: true,
    );

    final result = await ThumbnailFrameCapture.capture(
      player: player,
      requestedTime: const Duration(seconds: 1),
      delay: (_) async {},
    );

    expect(result.bytes, equals(const [1, 2, 5]));
    expect(result.timeMs, 1250);
    expect(player.playCalls, 1);
    expect(player.pauseCalls, 1);
    expect(player.sampleTimes, [
      const Duration(seconds: 1),
      const Duration(milliseconds: 1250),
    ]);
  });

  test('长视频显式 seek 使用播放器确认的 effective sample time', () async {
    final player = _FakeThumbnailPlayer(
      seekPosition: const Duration(seconds: 4321),
      screenshotBytes: Uint8List.fromList(const [4, 3, 2, 1]),
    );

    final result = await ThumbnailFrameCapture.capture(
      player: player,
      requestedTime: const Duration(seconds: 4321),
      delay: (_) async {},
    );

    expect(result.bytes, equals(const [4, 3, 2, 1]));
    expect(result.timeMs, 4321000);
  });

  test('短视频 fallback 仍使用播放器确认的有效采样点', () async {
    final player = _FakeThumbnailPlayer(
      seekPosition: const Duration(milliseconds: 750),
      fallbackPosition: const Duration(milliseconds: 750),
      screenshotBytes: Uint8List.fromList(const [1, 1, 1]),
      failFirstScreenshot: true,
    );

    final result = await ThumbnailFrameCapture.capture(
      player: player,
      requestedTime: const Duration(seconds: 1),
      delay: (_) async {},
    );

    expect(result.timeMs, 750);
    expect(player.sampleTimes, [
      const Duration(milliseconds: 750),
      const Duration(milliseconds: 750),
    ]);
  });

  test('两次截图都失败时保持无缩略图结果', () async {
    final player = _FakeThumbnailPlayer(
      seekPosition: const Duration(seconds: 1),
      screenshotBytes: null,
      failFirstScreenshot: true,
    );

    final result = await ThumbnailFrameCapture.capture(
      player: player,
      requestedTime: const Duration(seconds: 1),
      delay: (_) async {},
    );

    expect(result.bytes, isNull);
    expect(result.timeMs, isNull);
  });

  test('fallback 无法确认真实 position 时不写入估算时间的截图', () async {
    final player = _FakeThumbnailPlayer(
      seekPosition: const Duration(seconds: 1),
      screenshotBytes: Uint8List.fromList(const [1, 2, 3]),
      failFirstScreenshot: true,
      fallbackPositionUnavailable: true,
    );

    final result = await ThumbnailFrameCapture.capture(
      player: player,
      requestedTime: const Duration(seconds: 1),
      delay: (_) async {},
    );

    expect(result.bytes, isNull);
    expect(result.timeMs, isNull);
    expect(player.sampleTimes, [const Duration(seconds: 1)]);
  });

  test('seek 未确认时不使用当前帧作为缩略图', () async {
    final player = _FakeThumbnailPlayer(
      seekPosition: null,
      screenshotBytes: Uint8List.fromList(const [9, 9, 9]),
    );

    final result = await ThumbnailFrameCapture.capture(
      player: player,
      requestedTime: const Duration(seconds: 1),
      delay: (_) async {},
    );

    expect(result.bytes, isNull);
    expect(result.timeMs, isNull);
    expect(player.sampleTimes, isEmpty);
  });
}

final class _FakeThumbnailPlayer implements ThumbnailCapturePlayer {
  _FakeThumbnailPlayer({
    required this.seekPosition,
    required this.screenshotBytes,
    this.fallbackPosition,
    this.positionAfterScreenshot,
    this.reportedTimeMs,
    this.failFirstScreenshot = false,
    this.fallbackPositionUnavailable = false,
  });

  final Duration? seekPosition;
  final Duration? fallbackPosition;
  final Duration? positionAfterScreenshot;
  final int? reportedTimeMs;
  final Uint8List? screenshotBytes;
  final bool failFirstScreenshot;
  final bool fallbackPositionUnavailable;
  var _position = Duration.zero;
  var _screenshotCount = 0;
  var playCalls = 0;
  var pauseCalls = 0;

  @override
  Future<Duration?> seek(Duration position) async {
    final confirmedPosition = seekPosition;
    if (confirmedPosition == null) return null;
    _position = confirmedPosition;
    return confirmedPosition;
  }

  @override
  Future<void> play() async {
    playCalls += 1;
    _position = fallbackPosition ?? _position;
  }

  @override
  Future<void> pause() async {
    pauseCalls += 1;
  }

  @override
  Future<Duration?> effectiveFallbackSampleTime({
    required Duration from,
    required Duration elapsed,
  }) async {
    if (fallbackPositionUnavailable) return null;
    return fallbackPosition ?? from + elapsed;
  }

  @override
  Future<ThumbnailCaptureResult> captureFrame({
    required Duration sampleTime,
  }) async {
    final bytes = await _captureBytes(sampleTime);
    return (
      timeMs:
          reportedTimeMs ??
          (sampleTime.isNegative ? 0 : sampleTime.inMilliseconds),
      bytes: bytes,
    );
  }

  Future<Uint8List?> _captureBytes(Duration sampleTime) async {
    sampleTimes.add(sampleTime);
    _screenshotCount += 1;
    if (failFirstScreenshot && _screenshotCount == 1) return null;
    if (positionAfterScreenshot != null) {
      _position = positionAfterScreenshot!;
    }
    return screenshotBytes;
  }

  final List<Duration> sampleTimes = [];
}
