import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_native_surface_adapter.dart';
import 'package:player_session/src/backend/media_backend_selector.dart';
import 'package:player_session/src/media_player_session.dart';
import 'package:video_player/video_player.dart';

void main() {
  test(
    'system video selects native platform view when iOS preference is enabled',
    () {
      final plan = MediaPlayerSessionOpenPolicy.planOpen(
        sourcePath: '/tmp/video.mp4',
        isIOS: true,
        preferPlatformViewOnIOS: true,
        enableAvPlayerView: false,
        currentBackend: null,
      );
      final controller = VideoPlayerController.file(File('/tmp/video.mp4'));

      expect(plan.backend, MediaPlayerBackend.system);
      expect(plan.usePlatformViewForSystemPlayer, isTrue);
      final surface = MediaPlayerNativeSurfaceAdapter.build(
        controller: controller,
        fit: BoxFit.contain,
        usePlatformViewOnIos: plan.usePlatformViewForSystemPlayer,
        isIOS: true,
      );

      expect(surface, isA<SizedBox>());
      expect((surface as SizedBox).child, isA<UiKitView>());
    },
  );

  test('native platform-view preference falls back to VideoPlayer off iOS', () {
    final controller = VideoPlayerController.file(File('/tmp/video.mp4'));

    final surface = MediaPlayerNativeSurfaceAdapter.build(
      controller: controller,
      fit: BoxFit.contain,
      usePlatformViewOnIos: true,
      isIOS: false,
    );

    expect(surface, isA<FittedBox>());
    final fitted = surface as FittedBox;
    expect(fitted.child, isA<SizedBox>());
    expect((fitted.child! as SizedBox).child, isA<VideoPlayer>());
  });

  test('AVFoundation pigeon messages stay inside the native surface adapter', () {
    final packageFiles = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    final violations = <String>[];

    for (final file in packageFiles) {
      if (file.path.endsWith('media_player_native_surface_adapter.dart')) {
        continue;
      }
      if (file.readAsStringSync().contains(
        'video_player_avfoundation/src/messages.g.dart',
      )) {
        violations.add(file.path);
      }
    }

    expect(
      violations,
      isEmpty,
      reason:
          'AVFoundation internal messages must be isolated in the native adapter',
    );
  });
}
