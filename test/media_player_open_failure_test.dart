import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/player_session.dart';
import 'package:player_session/src/media_player_open_failure.dart';

void main() {
  const PlayerValue idle = PlayerValue(
    initialized: false,
    playing: false,
    buffering: true,
    completed: false,
    position: Duration(seconds: 3),
    duration: Duration.zero,
  );

  test('网络错误在初始化前标失败，initialized 后清掉，本地路径不标', () {
    final PlayerValue failed = MediaPlayerOpenFailure.applyEngineError(
      current: idle,
      generationCurrent: true,
      isNetwork: true,
    );
    expect(failed.openFailed, isTrue);
    expect(failed.buffering, isFalse);
    expect(failed.position, const Duration(seconds: 3));

    final PlayerValue stillFailed =
        MediaPlayerOpenFailure.applyKnownDuration(
          current: failed,
          duration: Duration.zero,
        );
    expect(stillFailed.initialized, isFalse);
    expect(stillFailed.openFailed, isTrue);

    final PlayerValue ready = MediaPlayerOpenFailure.applyKnownDuration(
      current: failed,
      duration: const Duration(seconds: 12),
    );
    expect(ready.initialized, isTrue);
    expect(ready.openFailed, isFalse);
    expect(ready.duration, const Duration(seconds: 12));

    final PlayerValue afterOpen = MediaPlayerOpenFailure.applyEngineError(
      current: ready,
      generationCurrent: true,
      isNetwork: true,
    );
    expect(afterOpen.openFailed, isFalse);
    expect(identical(afterOpen, ready), isTrue);

    final PlayerValue local = MediaPlayerOpenFailure.applyEngineError(
      current: idle,
      generationCurrent: true,
      isNetwork: false,
    );
    expect(local.openFailed, isFalse);
    expect(identical(local, idle), isTrue);

    final PlayerValue stale = MediaPlayerOpenFailure.applyEngineError(
      current: idle,
      generationCurrent: false,
      isNetwork: true,
    );
    expect(stale.openFailed, isFalse);
    expect(identical(stale, idle), isTrue);
  });
}
