import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/player_session.dart';
import 'package:player_session/src/media_player_kit_controller_binding.dart';

/// Controller attach / detach / no-op semantics.
class _FakeBinding implements PlayerSessionControllerBinding {
  int toggleCount = 0;
  int seekFractionCount = 0;
  int seekToCount = 0;
  int pauseForHandoffCount = 0;
  int setSpeedCount = 0;
  int setVolumeCount = 0;
  double? lastFraction;
  Duration? lastSeekTo;
  double? lastSpeed;
  double? lastVolume;
  PlayerValue _v = PlayerValue.uninitialized;

  void setValue(PlayerValue v) => _v = v;

  @override
  PlayerValue currentValue() => _v;

  @override
  Future<void> togglePlayPause() async {
    toggleCount++;
  }

  @override
  Future<void> seekToFraction(double fraction) async {
    seekFractionCount++;
    lastFraction = fraction;
  }

  @override
  Future<void> seekTo(Duration position) async {
    seekToCount++;
    lastSeekTo = position;
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    setSpeedCount++;
    lastSpeed = speed;
  }

  @override
  Future<void> setVolume(double volume) async {
    setVolumeCount++;
    lastVolume = volume;
  }

  @override
  Future<void> pauseForHandoff() async {
    pauseForHandoffCount++;
  }

  @override
  Future<PlayerEmbeddedTracks> readEmbeddedTracks() async =>
      PlayerEmbeddedTracks.empty;

  @override
  Future<bool> selectAudioTrack(String id) async => false;

  @override
  Future<bool> selectSubtitleTrack(String? id) async => false;

  @override
  Future<String?> readChapterListProperty() async => null;
}

void main() {
  group('PlayerSessionController', () {
    test('not attached by default — togglePlayPause is no-op', () async {
      final c = PlayerSessionController();
      expect(c.isAttached, isFalse);
      expect(c.value, isNull);
      await c.togglePlayPause(); // should not throw
    });

    test(
      'attach sets isAttached + value + delegates togglePlayPause',
      () async {
        final c = PlayerSessionController();
        final binding = _FakeBinding();
        c.attach(binding);
        expect(c.isAttached, isTrue);
        expect(c.value, isNotNull);
        await c.togglePlayPause();
        expect(binding.toggleCount, 1);
      },
    );

    test('setPlaybackSpeed delegates when attached', () async {
      final c = PlayerSessionController();
      final binding = _FakeBinding();
      c.attach(binding);
      await c.setPlaybackSpeed(1.5);
      expect(binding.setSpeedCount, 1);
      expect(binding.lastSpeed, 1.5);
    });

    test('detach with same binding clears state', () {
      final c = PlayerSessionController();
      final binding = _FakeBinding();
      c.attach(binding);
      c.detach(binding);
      expect(c.isAttached, isFalse);
      expect(c.value, isNull);
    });

    test('detach with different binding is no-op (identity check)', () {
      final c = PlayerSessionController();
      final b1 = _FakeBinding();
      final b2 = _FakeBinding();
      c.attach(b1);
      c.detach(b2); // stale unmount of a sibling
      expect(c.isAttached, isTrue);
      expect(c.value, isNotNull);
    });

    test('re-attach swaps binding', () async {
      final c = PlayerSessionController();
      final b1 = _FakeBinding();
      final b2 = _FakeBinding();
      c.attach(b1);
      c.attach(b2);
      await c.togglePlayPause();
      expect(b1.toggleCount, 0);
      expect(b2.toggleCount, 1);
    });

    test('value reflects current binding snapshot', () {
      final c = PlayerSessionController();
      final binding = _FakeBinding();
      c.attach(binding);
      binding.setValue(
        PlayerValue.uninitialized.copyWith(
          playing: true,
          position: const Duration(seconds: 5),
          duration: const Duration(seconds: 60),
        ),
      );
      expect(c.value!.playing, isTrue);
      expect(c.value!.position.inSeconds, 5);
      expect(c.value!.duration.inSeconds, 60);
    });

    test('seekToFraction / seekTo / seekBy delegate when attached', () async {
      final c = PlayerSessionController();
      final binding = _FakeBinding();
      binding.setValue(
        PlayerValue.uninitialized.copyWith(
          position: const Duration(seconds: 10),
          duration: const Duration(seconds: 100),
        ),
      );
      c.attach(binding);

      await c.seekToFraction(0.25);
      expect(binding.seekFractionCount, 1);
      expect(binding.lastFraction, 0.25);

      await c.seekTo(const Duration(seconds: 40));
      expect(binding.seekToCount, 1);
      expect(binding.lastSeekTo, const Duration(seconds: 40));

      await c.seekBy(const Duration(seconds: -3));
      expect(binding.seekToCount, 2);
      expect(binding.lastSeekTo, const Duration(seconds: 7));
    });

    test('seek helpers are no-op when not attached', () async {
      final c = PlayerSessionController();
      await c.seekToFraction(0.5);
      await c.seekTo(Duration.zero);
      await c.seekBy(const Duration(seconds: 1));
    });

    test('pauseForHandoff delegates when attached', () async {
      final c = PlayerSessionController();
      final binding = _FakeBinding();
      c.attach(binding);
      await c.pauseForHandoff();
      expect(binding.pauseForHandoffCount, 1);
    });

    test('pauseForHandoff is no-op when not attached', () async {
      final c = PlayerSessionController();
      await c.pauseForHandoff(); // should not throw
    });
  });
}
