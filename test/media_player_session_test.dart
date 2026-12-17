import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/player_session.dart';
import 'package:player_session/src/backend/media_backend_selector.dart';
import 'package:player_session/src/media_player_session.dart';

void main() {
  group('MediaPlayerSessionPolicy', () {
    test('canSeek / clampSeek / fraction / delta', () {
      const idle = MediaPlayerSessionSnapshot.empty;
      expect(MediaPlayerSessionPolicy.canSeek(idle), isFalse);

      const ready = MediaPlayerSessionSnapshot(
        hasSource: true,
        initialized: true,
        playing: false,
        position: Duration(seconds: 2),
        duration: Duration(seconds: 10),
        sourcePath: '/a.mp4',
      );
      expect(MediaPlayerSessionPolicy.canSeek(ready), isTrue);
      expect(
        MediaPlayerSessionPolicy.clampSeek(
          target: const Duration(seconds: 99),
          duration: const Duration(seconds: 10),
        ),
        const Duration(seconds: 10),
      );
      expect(
        MediaPlayerSessionPolicy.seekTargetFromFraction(
          fraction: 0.5,
          duration: const Duration(seconds: 10),
        ),
        const Duration(seconds: 5),
      );
      expect(
        MediaPlayerSessionPolicy.seekTargetFromDelta(
          position: const Duration(seconds: 8),
          duration: const Duration(seconds: 10),
          delta: const Duration(seconds: 5),
        ),
        const Duration(seconds: 10),
      );
    });

    test('volume / speed / background', () {
      expect(MediaPlayerSessionPolicy.clampVolume(1.5), 1.0);
      expect(MediaPlayerSessionPolicy.clampVolume(-0.1), 0.0);
      expect(MediaPlayerSessionPolicy.clampPlaybackSpeed(0), 0.25);
      expect(MediaPlayerSessionPolicy.clampPlaybackSpeed(9), 4.0);
      expect(
        MediaPlayerSessionPolicy.shouldPauseOnBackground(
          pauseOnBackground: true,
          isPlaying: true,
        ),
        isTrue,
      );
      expect(
        MediaPlayerSessionPolicy.shouldPauseOnBackground(
          pauseOnBackground: false,
          isPlaying: true,
        ),
        isFalse,
      );
    });
  });

  group('MediaPlayerSessionOpenPolicy', () {
    test('planOpen iOS mp4 → system；mkv → mediaKit', () {
      final systemPlan = MediaPlayerSessionOpenPolicy.planOpen(
        sourcePath: '/tmp/a.mp4',
        isIOS: true,
        preferPlatformViewOnIOS: false,
        enableAvPlayerView: false,
        currentBackend: null,
      );
      expect(systemPlan.backend, MediaPlayerBackend.system);
      expect(
        systemPlan.primaryAction,
        MediaPlayerOpenPrimaryAction.initializeSystem,
      );
      expect(systemPlan.disposePreviousControllers, isFalse);

      final kitPlan = MediaPlayerSessionOpenPolicy.planOpen(
        sourcePath: '/tmp/a.mkv',
        isIOS: true,
        preferPlatformViewOnIOS: true,
        enableAvPlayerView: true,
        currentBackend: MediaPlayerBackend.system,
      );
      expect(kitPlan.backend, MediaPlayerBackend.mediaKit);
      expect(
        kitPlan.primaryAction,
        MediaPlayerOpenPrimaryAction.initializeMediaKit,
      );
      expect(kitPlan.disposePreviousControllers, isTrue);
      expect(kitPlan.useAvPlayerView, isFalse);
    });

    test('planSystemFallback / isNetworkSource', () {
      final fallback = MediaPlayerSessionOpenPolicy.planSystemFallback(
        sourcePath: '/tmp/a.mp4',
        currentBackend: MediaPlayerBackend.system,
      );
      expect(fallback.backend, MediaPlayerBackend.mediaKit);
      expect(fallback.disposePreviousControllers, isTrue);
      expect(
        MediaPlayerSessionOpenPolicy.isNetworkSource('https://x/y.mp4'),
        isTrue,
      );
      expect(
        MediaPlayerSessionOpenPolicy.isNetworkSource('/tmp/a.mp4'),
        isFalse,
      );
    });
  });

  group('MediaPlayerSession', () {
    test('openSource / applyPlayerValue / resolveSeek', () {
      final session = MediaPlayerSession();
      session.openSource('/video.mp4');
      expect(session.snapshot.hasSource, isTrue);
      expect(session.snapshot.sourcePath, '/video.mp4');
      expect(session.snapshot.initialized, isFalse);
      expect(session.resolveSeek(const Duration(seconds: 1)), isNull);

      session.applyPlayerValue(
        const PlayerValue(
          initialized: true,
          playing: true,
          buffering: false,
          completed: false,
          position: Duration(seconds: 1),
          duration: Duration(seconds: 20),
        ),
      );
      expect(session.snapshot.initialized, isTrue);
      expect(session.snapshot.playing, isTrue);
      expect(
        session.resolveSeek(const Duration(seconds: 50)),
        const Duration(seconds: 20),
      );
      expect(
        session.resolveSeekFraction(0.25),
        const Duration(seconds: 5),
      );
      expect(
        session.resolveSeekBy(const Duration(seconds: 3)),
        const Duration(seconds: 4),
      );
      expect(session.setVolume(2), 1.0);
      expect(session.snapshot.volume, 1.0);
      expect(session.setPlaybackSpeed(8), 4.0);
      session.clear();
      expect(session.snapshot.hasSource, isFalse);
      expect(session.snapshot.volume, 1.0);
      expect(session.backend, isNull);
    });

    test('planOpen records backend and planSystemFallback switches', () {
      final session = MediaPlayerSession();
      final plan = session.planOpen(
        sourcePath: '/tmp/a.mp4',
        isIOS: true,
        preferPlatformViewOnIOS: false,
        enableAvPlayerView: false,
      );
      expect(session.backend, MediaPlayerBackend.system);
      expect(plan.backend, MediaPlayerBackend.system);
      expect(session.snapshot.sourcePath, '/tmp/a.mp4');

      final fallback = session.planSystemFallback(sourcePath: '/tmp/a.mp4');
      expect(session.backend, MediaPlayerBackend.mediaKit);
      expect(fallback.primaryAction, MediaPlayerOpenPrimaryAction.initializeMediaKit);
    });
  });
}
