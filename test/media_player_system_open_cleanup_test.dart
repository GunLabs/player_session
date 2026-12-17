import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/player_session.dart';
import 'package:player_session/src/backend/media_backend_selector.dart';
import 'package:player_session/src/media_player_backend_adapter.dart';
import 'package:player_session/src/media_player_backend_port.dart';
import 'package:player_session/src/media_player_session.dart';
import 'package:player_session/src/media_player_system_opener.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

final class _Platform extends VideoPlayerPlatform {
  bool failCreate = false;
  final events = StreamController<VideoEvent>();
  final disposing = Completer<void>();
  final release = Completer<void>();
  final created = Completer<void>();
  final subscribed = Completer<void>();

  @override
  Future<void> init() async {}
  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    created.complete();
    if (failCreate) throw PlatformException(code: 'create');
    return 1;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) {
    subscribed.complete();
    return events.stream;
  }

  @override
  Future<void> dispose(int playerId) async {
    disposing.complete();
    await release.future;
  }
}

Future<void> _openSystem() async {
  await MediaPlayerSystemOpener.open(
    request: const MediaPlayerSystemOpenRequest(
      path: '/fixture.mp4',
      loop: false,
      autoPlay: false,
      usePlatformView: false,
      playbackSpeed: 1,
      volume: 1,
    ),
    log: (_) {},
    readValue: () => PlayerValue.uninitialized,
    writeValue: (_) {},
    onPlaying: () {},
    onPausedOrBufferingKeepVisible: () {},
    onCompleted: () {},
    isLoop: () => false,
  );
}

Future<void> _runFallback(void Function() fallback) {
  final port = MediaPlayerBackendOpenAdapter(
    onDisposeControllers: () async {},
    onInitializeSystem: (_) => _openSystem(),
    onInitializeSystemPlatformView: () async {},
    onInitializeMediaKit: (_) async => fallback(),
    onPrepareAvPlayerUrl: ({required sourcePath, required isNetwork}) async {},
  );
  return MediaPlayerOpenRunner(port).run(
    MediaPlayerSessionOpenPolicy.planOpen(
      sourcePath: '/fixture.mp4',
      isIOS: true,
      preferPlatformViewOnIOS: false,
      enableAvPlayerView: false,
      currentBackend: null,
    ),
    onSystemFailure: (error, stack) async =>
        MediaPlayerSessionOpenPolicy.planSystemFallback(
          sourcePath: '/fixture.mp4',
          currentBackend: MediaPlayerBackend.system,
        ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final original = VideoPlayerPlatform.instance;
  tearDown(() => VideoPlayerPlatform.instance = original);
  test('create 抛错不被上游未完成 dispose 阻断 fallback', () async {
    final platform = _Platform()..failCreate = true;
    VideoPlayerPlatform.instance = platform;
    var fallback = false;
    unawaited(_runFallback(() => fallback = true));
    await platform.created.future;
    expect(platform.created.isCompleted, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    expect(fallback, isTrue);
    expect(platform.disposing.isCompleted, isFalse);
    unawaited(platform.events.close());
  });
  test('已创建的初始化事件错误必须完整释放才 fallback', () async {
    final platform = _Platform();
    VideoPlayerPlatform.instance = platform;
    var fallback = false;
    final done = _runFallback(() => fallback = true);
    await platform.subscribed.future;
    expect(platform.subscribed.isCompleted, isTrue);
    platform.events.addError(PlatformException(code: 'init', message: 'init'));
    await platform.disposing.future.timeout(const Duration(seconds: 2));
    expect(platform.disposing.isCompleted, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    expect(fallback, isFalse, reason: '已创建后端不可被 timeout 绕过');
    platform.release.complete();
    await done;
    expect(fallback, isTrue);
    await platform.events.close();
  });
}
