import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_lifecycle_policy.dart';

void main() {
  group('MediaPlayerDisposePolicy', () {
    test('leaving player always uses full dispose', () {
      expect(
        MediaPlayerDisposePolicy.plan(),
        MediaPlayerDisposePath.fullDispose,
        reason: '离开播放器必须遵守 player-scoped teardown，不得转移到 orphan slot',
      );
    });
  });

  group('MediaPlayerLifecyclePolicy', () {
    test('resumed platform-view → refresh', () {
      final actions = MediaPlayerLifecyclePolicy.plan(
        state: AppLifecycleState.resumed,
        usePlatformViewForSystemPlayer: true,
        shouldPausePlayback: false,
      );
      expect(actions, [MediaPlayerLifecycleAction.refreshPlatformViewValue]);
    });

    test('paused + shouldPause → pausePlayback', () {
      final actions = MediaPlayerLifecyclePolicy.plan(
        state: AppLifecycleState.paused,
        usePlatformViewForSystemPlayer: false,
        shouldPausePlayback: true,
      );
      expect(actions, [MediaPlayerLifecycleAction.pausePlayback]);
    });

    test('inactive without pause flag → none', () {
      final actions = MediaPlayerLifecyclePolicy.plan(
        state: AppLifecycleState.inactive,
        usePlatformViewForSystemPlayer: false,
        shouldPausePlayback: false,
      );
      expect(actions, [MediaPlayerLifecycleAction.none]);
    });

    test('resumed without platform-view → none', () {
      final actions = MediaPlayerLifecyclePolicy.plan(
        state: AppLifecycleState.resumed,
        usePlatformViewForSystemPlayer: false,
        shouldPausePlayback: false,
      );
      expect(actions, [MediaPlayerLifecycleAction.none]);
    });
  });
}
