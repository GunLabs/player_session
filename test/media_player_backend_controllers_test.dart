import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/backend/media_backend_selector.dart';
import 'package:player_session/src/media_player_backend_controllers.dart';
import 'package:video_player/video_player.dart';

class _ClosingController extends VideoPlayerController {
  _ClosingController() : super.file(File('/unit-only-never-opened.mp4'));
  final closed = Completer<void>();
  @override
  Future<void> dispose() async {
    await closed.future;
    await super.dispose();
  }
}

void main() {
  test('系统循环不打开只会停在开头的插件开关', () async {
    final slot = MediaPlayerBackendControllers();
    final controller = VideoPlayerController.file(File('/never-opened.mp4'));
    slot.system = controller;
    await slot.setLoopMode(backend: MediaPlayerBackend.system, loop: true);
    expect(controller.value.isLooping, isFalse);
    await slot.setLoopMode(backend: MediaPlayerBackend.system, loop: false);
    expect(controller.value.isLooping, isFalse);
    await slot.disposeSystem();
  });
  test('system dispose 等待真实 Future 且迟到完成不清除替代 controller', () async {
    final slot = MediaPlayerBackendControllers();
    final old = _ClosingController();
    final replacement = _ClosingController();
    slot.system = old;
    var finished = false;
    final closing = slot.disposeSystem().then((_) => finished = true);
    await Future<void>.delayed(Duration.zero);
    expect(finished, isFalse);
    expect(slot.system, same(old));
    slot.system = replacement;
    old.closed.complete();
    await closing;
    expect(slot.system, same(replacement));
    replacement.closed.complete();
    await slot.disposeAll();
    expect(slot.system, isNull);
  });
  test('MediaPlayerBackendControllers starts empty', () {
    final slot = MediaPlayerBackendControllers();
    expect(slot.hasSystem, isFalse);
    expect(slot.hasMediaKit, isFalse);
    expect(slot.system, isNull);
    expect(slot.mediaKit, isNull);
    expect(slot.subscriptions, isEmpty);
  });

  test('setLoopMode no-op when controllers missing', () async {
    final slot = MediaPlayerBackendControllers();
    await slot.setLoopMode(backend: MediaPlayerBackend.system, loop: true);
    await slot.setLoopMode(backend: MediaPlayerBackend.mediaKit, loop: true);
    expect(slot.hasSystem, isFalse);
    expect(slot.hasMediaKit, isFalse);
  });

  test('cancelSubscriptions is safe when empty', () async {
    final slot = MediaPlayerBackendControllers();
    await slot.cancelSubscriptions();
    expect(slot.subscriptions, isEmpty);
  });
}
