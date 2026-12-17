import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/backend/media_backend_selector.dart';
import 'package:player_session/src/media_player_backend_port.dart';
import 'package:player_session/src/media_player_session.dart';

final class _FakePort implements MediaPlayerBackendOpenPort {
  final List<String> calls = <String>[];
  bool failSystem = false;

  @override
  Future<void> disposeControllers() async => calls.add('dispose');

  @override
  Future<void> initializeSystem(String path) async {
    calls.add('system:$path');
    if (failSystem) {
      throw StateError('system fail');
    }
  }

  @override
  Future<void> initializeSystemPlatformView() async {
    calls.add('platformView');
    if (failSystem) {
      throw StateError('system fail');
    }
  }

  @override
  Future<void> initializeMediaKit(String path) async => calls.add('kit:$path');

  @override
  Future<void> prepareAvPlayerUrl({
    required String sourcePath,
    required bool isNetwork,
  }) async => calls.add('url:$sourcePath:$isNetwork');
}

void main() {
  test('runner executes system plan', () async {
    final port = _FakePort();
    final plan = MediaPlayerSessionOpenPolicy.planOpen(
      sourcePath: '/a.mp4',
      isIOS: true,
      preferPlatformViewOnIOS: false,
      enableAvPlayerView: false,
      currentBackend: null,
    );
    await MediaPlayerOpenRunner(port).run(
      plan,
      onSystemFailure: (e, st) async =>
          MediaPlayerSessionOpenPolicy.planSystemFallback(
            sourcePath: '/a.mp4',
            currentBackend: MediaPlayerBackend.system,
          ),
    );
    expect(port.calls, ['system:/a.mp4']);
  });

  test('runner falls back to media_kit on system failure', () async {
    final port = _FakePort()..failSystem = true;
    final plan = MediaPlayerSessionOpenPolicy.planOpen(
      sourcePath: '/a.mp4',
      isIOS: true,
      preferPlatformViewOnIOS: false,
      enableAvPlayerView: false,
      currentBackend: null,
    );
    await MediaPlayerOpenRunner(port).run(
      plan,
      onSystemFailure: (e, st) async =>
          MediaPlayerSessionOpenPolicy.planSystemFallback(
            sourcePath: '/a.mp4',
            currentBackend: MediaPlayerBackend.system,
          ),
    );
    expect(port.calls, contains('system:/a.mp4'));
    expect(port.calls, contains('dispose'));
    expect(port.calls, contains('kit:/a.mp4'));
  });
}
