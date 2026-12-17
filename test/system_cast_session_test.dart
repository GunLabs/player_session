import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/player_session.dart';
import 'package:player_session/src/native_capability_contract.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channelName = MediaPlayerKitNativeChannels.systemCast;

  group('SystemCastOpenRequest', () {
    test('toMap serializes all fields', () {
      const request = SystemCastOpenRequest(
        url: 'https://example.com/video.mp4',
        positionMs: 12345,
        rate: 1.5,
        volume: 0.8,
      );
      expect(request.toMap(), {
        'url': 'https://example.com/video.mp4',
        'positionMs': 12345,
        'rate': 1.5,
        'volume': 0.8,
      });
    });
  });

  group('SystemCastSession', () {
    late List<MethodCall> log;
    late SystemCastSession session;

    setUp(() {
      log = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel(channelName), (
            MethodCall call,
          ) async {
            log.add(call);
            switch (call.method) {
              case MediaPlayerKitNativeMethods.systemCastGetPositionMs:
                return 4200;
              default:
                return null;
            }
          });
      session = SystemCastSession();
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel(channelName), null);
    });

    test('open invokes channel with correct map', () async {
      const request = SystemCastOpenRequest(
        url: 'file:///tmp/a.mp4',
        positionMs: 1000,
        rate: 1.0,
        volume: 0.5,
      );
      await session.open(request);
      expect(log, hasLength(1));
      expect(log.single.method, MediaPlayerKitNativeMethods.systemCastOpen);
      expect(log.single.arguments, request.toMap());
    });

    test('getPositionMs returns int from channel', () async {
      final position = await session.getPositionMs();
      expect(position, 4200);
      expect(
        log.single.method,
        MediaPlayerKitNativeMethods.systemCastGetPositionMs,
      );
    });

    test('setRate / setVolume / teardown invoke channel', () async {
      await session.setRate(1.25);
      await session.setVolume(0.3);
      await session.teardown();
      expect(log.map((c) => c.method).toList(), [
        MediaPlayerKitNativeMethods.systemCastSetRate,
        MediaPlayerKitNativeMethods.systemCastSetVolume,
        MediaPlayerKitNativeMethods.systemCastTeardown,
      ]);
      expect(log[0].arguments, 1.25);
      expect(log[1].arguments, 0.3);
      expect(log[2].arguments, isNull);
    });

    test('showRoutePicker invokes channel', () async {
      await session.showRoutePicker();
      expect(
        log.single.method,
        MediaPlayerKitNativeMethods.systemCastShowRoutePicker,
      );
      expect(log.single.arguments, isNull);
    });

    test('showRoutePicker passes anchor map', () async {
      await session.showRoutePicker(x: 10, y: 20, width: 32, height: 32);
      expect(
        log.single.method,
        MediaPlayerKitNativeMethods.systemCastShowRoutePicker,
      );
      expect(log.single.arguments, {
        'x': 10.0,
        'y': 20.0,
        'width': 32.0,
        'height': 32.0,
      });
    });

    test('hasActivePlayer returns bool from channel', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel(channelName), (
            MethodCall call,
          ) async {
            log.add(call);
            if (call.method ==
                MediaPlayerKitNativeMethods.systemCastHasActivePlayer) {
              return true;
            }
            return null;
          });
      expect(await session.hasActivePlayer(), isTrue);
      expect(
        log.single.method,
        MediaPlayerKitNativeMethods.systemCastHasActivePlayer,
      );
    });

    test('injectable channel is used when provided', () async {
      const customName = 'media_player_kit/system_cast_test_custom';
      final customLog = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel(customName), (
            MethodCall call,
          ) async {
            customLog.add(call);
            return null;
          });
      final custom = SystemCastSession(
        channel: const MethodChannel(customName),
      );
      await custom.open(
        const SystemCastOpenRequest(
          url: 'x',
          positionMs: 0,
          rate: 1,
          volume: 1,
        ),
      );
      expect(customLog, hasLength(1));
      expect(
        customLog.single.method,
        MediaPlayerKitNativeMethods.systemCastOpen,
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel(customName), null);
    });
  });

  group('PlayerSessionController.pauseForHandoff', () {
    test('no-op when not attached', () async {
      final c = PlayerSessionController();
      expect(c.isAttached, isFalse);
      await c.pauseForHandoff(); // should not throw
    });
  });
}
