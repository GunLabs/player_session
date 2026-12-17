import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/backend/media_backend_selector.dart';
import 'package:player_session/src/media_player_playback_ops.dart';
import 'package:player_session/src/media_player_session.dart';

void main() {
  test('seekToFraction no-op when session cannot resolve', () async {
    final session = MediaPlayerSession();
    var seekCalled = false;
    await MediaPlayerPlaybackOps.seekToFraction(
      session: session,
      fraction: 0.5,
      seekTo: (_) async {
        seekCalled = true;
      },
    );
    expect(seekCalled, isFalse);
  });

  test('stop / pause no-op when controllers null', () async {
    await MediaPlayerPlaybackOps.stop(
      backend: MediaPlayerBackend.system,
      system: null,
      mediaKit: null,
    );
    await MediaPlayerPlaybackOps.stop(
      backend: MediaPlayerBackend.mediaKit,
      system: null,
      mediaKit: null,
    );
    await MediaPlayerPlaybackOps.pause(
      backend: MediaPlayerBackend.system,
      system: null,
      mediaKit: null,
    );
    await MediaPlayerPlaybackOps.pause(
      backend: MediaPlayerBackend.mediaKit,
      system: null,
      mediaKit: null,
    );
  });

  test('toggle no-op without controllers', () async {
    final logs = <String>[];
    await MediaPlayerPlaybackOps.toggle(
      backend: MediaPlayerBackend.system,
      system: null,
      mediaKit: null,
      mediaKitPlaying: false,
      log: logs.add,
      onPausedKeepVisible: () {},
      onPlayingShowControls: () {},
    );
    expect(logs, isEmpty);

    await MediaPlayerPlaybackOps.toggle(
      backend: MediaPlayerBackend.mediaKit,
      system: null,
      mediaKit: null,
      mediaKitPlaying: true,
      log: logs.add,
      onPausedKeepVisible: () {},
      onPlayingShowControls: () {},
    );
    expect(logs, isEmpty);
  });

  test('setPlaybackSpeed / setVolume return session-clamped without controllers',
      () async {
    final session = MediaPlayerSession();
    final speed = await MediaPlayerPlaybackOps.setPlaybackSpeed(
      session: session,
      speed: 2.0,
      backend: MediaPlayerBackend.system,
      system: null,
      mediaKit: null,
      log: (_) {},
    );
    expect(speed, greaterThan(0));

    final volume = await MediaPlayerPlaybackOps.setVolume(
      session: session,
      volume: 0.5,
      backend: MediaPlayerBackend.mediaKit,
      system: null,
      mediaKit: null,
      log: (_) {},
    );
    expect(volume, inInclusiveRange(0.0, 1.0));
  });
}
