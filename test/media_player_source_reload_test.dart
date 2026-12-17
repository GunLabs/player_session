import 'dart:ffi';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:player_session/player_session.dart';
import 'package:player_session/src/media_player_media_kit_opener.dart';

void main() {
  const mpv = String.fromEnvironment('GPLAY_TEST_MPV_PATH');
  testWidgets('同一 Kit State 换源的 await 窗口不把 A controls 附到 B', (tester) async {
    // 只加载现有构建产物；顺序来自这些 framework 的 otool 依赖，不改 loader/rpath。
    final frameworks = File(mpv).parent.parent.path;
    for (final name in [
      'Png16',
      'Harfbuzz',
      'Freetype',
      'Fribidi',
      'Ass',
      'Avutil',
      'Dav1d',
      'Swresample',
      'Swscale',
      'Avcodec',
      'Avfilter',
      'Xml2',
      'Mbedcrypto',
      'Mbedx509',
      'Mbedtls',
      'Avformat',
      'Uchardet',
    ]) {
      DynamicLibrary.open('$frameworks/$name.framework/$name');
    }
    MediaKit.ensureInitialized(libmpv: mpv);
    final fixture = File('${Directory.systemTemp.path}/p7d-kit-reload.wav');
    final wav = ByteData(160044);
    for (final (offset, text) in [(0, 'RIFF'), (8, 'WAVEfmt '), (36, 'data')]) {
      for (var i = 0; i < text.length; i++) {
        wav.setUint8(offset + i, text.codeUnitAt(i));
      }
    }
    for (final (offset, value) in [
      (4, 160036),
      (16, 16),
      (24, 8000),
      (28, 16000),
      (40, 160000),
    ]) {
      wav.setUint32(offset, value, Endian.little);
    }
    for (final (offset, value) in [(20, 1), (22, 1), (32, 2), (34, 16)]) {
      wav.setUint16(offset, value, Endian.little);
    }
    await tester.runAsync(() => fixture.writeAsBytes(wav.buffer.asUint8List()));
    final fixtureB = File('${Directory.systemTemp.path}/p7d-kit-reload-b.wav');
    await tester.runAsync(
      () => fixtureB.writeAsBytes(wav.buffer.asUint8List()),
    );
    final messenger = tester.binding.defaultBinaryMessenger;
    var closed = false, lateCreates = 0, lateValues = 0;
    final created = <int>[];
    final active = <int>{};
    final overlappingOutputs = <Set<int>>[];
    Completer<void>? nextCreate;
    const video = MethodChannel('com.alexmercerind/media_kit_video');
    messenger.setMockMethodCallHandler(video, (call) async {
      if (call.method == 'VideoOutputManager.Create') {
        final handle = int.parse((call.arguments as Map)['handle'] as String);
        if (active.isNotEmpty) overlappingOutputs.add(Set.of(active));
        active.add(handle);
        created.add(handle);
        if (closed) lateCreates++;
        await nextCreate?.future;
        await messenger.handlePlatformMessage(
          video.name,
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('VideoOutput.Resize', {
              'handle': handle,
              'id': handle,
              'rect': {'left': 0, 'top': 0, 'width': 1, 'height': 1},
            }),
          ),
          (_) {},
        );
      }
      if (call.method == 'VideoOutputManager.Dispose') {
        active.remove(int.parse((call.arguments as Map)['handle'] as String));
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(video, null));
    addTearDown(() async {
      if (nextCreate != null && !nextCreate.isCompleted) {
        nextCreate.complete();
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(seconds: 6));
    });
    Future<void> waitFor(bool Function() ready) async {
      tester.binding.scheduleFrame();
      await tester.pump();
      for (var i = 0; i < 100 && !ready(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(ready(), isTrue, reason: '原生操作须在有限 real/fake 交替内完成');
    }

    Future<T> finish<T>(Future<T> operation) async {
      var done = false;
      late T result;
      Object? failure;
      operation.then(
        (value) {
          result = value;
          done = true;
        },
        onError: (Object e) {
          failure = e;
          done = true;
        },
      );
      await waitFor(() => done);
      if (failure != null) throw failure!;
      return result;
    }

    final callbackValues = <bool>[];
    final callbackGate = Completer<void>();
    var returned = false;
    final compatOpen =
        MediaPlayerMediaKitOpener.open(
          request: MediaPlayerMediaKitOpenRequest(
            path: fixture.path,
            autoPlay: false,
            loop: false,
            playbackSpeed: 1,
            volume: 1,
          ),
          attachListeners: (_) {},
          setLoopMode: (loop) {
            callbackValues.add(loop);
            return callbackGate.future;
          },
        ).then((opened) {
          returned = true;
          return opened;
        });
    MediaPlayerMediaKitOpenResult? compat;
    try {
      await waitFor(() => callbackValues.isNotEmpty);
      expect(returned, isFalse, reason: '旧回调的 Future 仍须被 await');
      callbackGate.complete();
      final opened = await finish<MediaPlayerMediaKitOpenResult>(compatOpen);
      compat = opened;
      expect(callbackValues, [false]);
      expect(opened.player.state.playlistMode, PlaylistMode.none);
    } finally {
      if (!callbackGate.isCompleted) callbackGate.complete();
      final closing =
          compat ?? await finish<MediaPlayerMediaKitOpenResult>(compatOpen);
      await finish(closing.player.dispose());
    }
    created.clear();
    var clock = Duration.zero;
    final controlsPaths = <String>[];
    final controller = PlayerSessionController();
    Widget player(String path, {bool loop = false}) => Directionality(
      textDirection: TextDirection.ltr,
      child: PlayerSession(
        sourcePath: path,
        autoPlay: false,
        loop: loop,
        controller: controller,
        onValueChanged: (_) {
          if (closed) lateValues++;
        },
        controlsBuilder: (_, controls) {
          controlsPaths.add(path);
          clock = controls.value.position;
          return const SizedBox.shrink();
        },
      ),
    );
    await tester.pumpWidget(player(fixture.path, loop: true));
    for (
      var i = 0;
      i < 100 && find.byType(PlayerSessionShell).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    final state = tester.state(find.byType(PlayerSession));
    Player nativePlayer() =>
        (tester
                    .widget<PlayerSessionShell>(
                      find.byType(PlayerSessionShell),
                    )
                    .videoWidget
                as Video)
            .controller
            .player;
    expect(nativePlayer().state.playlistMode, PlaylistMode.single);
    // Shell 原本接收 Kit 的 ValueNotifier；测试在这条既有 seam 注入后端值。
    final values =
        tester
                .widget<PlayerSessionShell>(find.byType(PlayerSessionShell))
                .valueListenable
            as ValueNotifier<PlayerValue>;
    values.value = PlayerValue.uninitialized.copyWith(
      initialized: true,
      position: const Duration(seconds: 2),
      duration: const Duration(seconds: 10),
    );
    await tester.pump();
    expect(controlsPaths, contains(fixture.path));
    controlsPaths.clear();
    clock = Duration.zero;
    nextCreate = Completer<void>();
    await tester.pumpWidget(player(fixtureB.path, loop: true));
    expect(tester.state(find.byType(PlayerSession)), same(state));
    expect(controlsPaths, isEmpty);
    expect(clock, Duration.zero);
    for (var i = 0; i < 100 && created.length < 2; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(created.length, 2);
    await tester.pumpWidget(player(fixtureB.path));
    nextCreate.complete();
    nextCreate = null;
    for (var i = 0; i < 100 && !controlsPaths.contains(fixtureB.path); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(controlsPaths, contains(fixtureB.path));
    expect(controller.value?.initialized, isTrue);
    expect(controller.value?.duration.inSeconds, 10);
    expect(nativePlayer().state.playlistMode, PlaylistMode.none);
    expect(clock, Duration.zero);
    final missing = '${Directory.systemTemp.path}/p7d-missing-source.wav';
    await tester.pumpWidget(player(missing));
    for (var i = 0; i < 100 && created.length < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(created.length, 3);
    expect(controller.value?.initialized, isFalse);
    controlsPaths.clear();
    await tester.pumpWidget(player(fixture.path));
    for (var i = 0; i < 100 && !controlsPaths.contains(fixture.path); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(controlsPaths, contains(fixture.path));
    expect(controller.value?.initialized, isTrue);
    expect(controller.value?.duration.inSeconds, 10);
    await tester.pumpWidget(player(fixtureB.path));
    closed = true;
    await tester.pumpWidget(const SizedBox.shrink());
    // 原生 stop/dispose 经过 event loop；限定 5 秒等待本次输出释放，不跑无限 settle。
    for (var i = 0; i < 50 && active.isNotEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    // NativePlayer 在 fake clock 安排的临时 playlist 删除在主体内结清。
    await tester.pump(const Duration(seconds: 6));
    expect(controller.isAttached, isFalse);
    expect(lateCreates, 0);
    expect(lateValues, 0);
    expect(active, isEmpty);
    expect(overlappingOutputs, isEmpty, reason: '上一片输出必须释放后才能创建下一片');
  }, skip: mpv.isEmpty);
}
