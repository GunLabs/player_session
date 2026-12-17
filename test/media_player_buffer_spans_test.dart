import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/player_session.dart';
import 'package:player_session/src/media_player_buffer_span_math.dart';
import 'package:player_session/src/media_player_open_failure.dart';

void main() {
  test('fromAbsoluteEnd starts at the current position', () {
    expect(
      MediaPlayerBufferSpans.fromAbsoluteEnd(
        position: const Duration(seconds: 4),
        end: const Duration(seconds: 12),
      ),
      [
        PlayerBufferSpan(
          start: const Duration(seconds: 4),
          end: const Duration(seconds: 12),
        ),
      ],
    );
  });

  test('fromAbsoluteEnd is empty when the end is not ahead of position', () {
    expect(
      MediaPlayerBufferSpans.fromAbsoluteEnd(
        position: const Duration(seconds: 12),
        end: const Duration(seconds: 12),
      ),
      isEmpty,
    );
    expect(
      MediaPlayerBufferSpans.fromAbsoluteEnd(
        position: const Duration(seconds: 12),
        end: const Duration(seconds: 11),
      ),
      isEmpty,
    );
  });

  test('fromRanges keeps positive spans and drops the rest', () {
    expect(
      MediaPlayerBufferSpans.fromRanges(const [
        (start: Duration(seconds: 1), end: Duration(seconds: 1)),
        (start: Duration(seconds: 2), end: Duration(seconds: 5)),
        (start: Duration(seconds: 8), end: Duration(seconds: 6)),
        (start: Duration(seconds: 9), end: Duration(seconds: 11)),
      ]),
      [
        PlayerBufferSpan(
          start: const Duration(seconds: 2),
          end: const Duration(seconds: 5),
        ),
        PlayerBufferSpan(
          start: const Duration(seconds: 9),
          end: const Duration(seconds: 11),
        ),
      ],
    );
  });

  test('open failure mark keeps position and duration', () {
    final marked = MediaPlayerOpenFailure.mark(
      const PlayerValue(
        initialized: false,
        playing: false,
        buffering: true,
        completed: false,
        position: Duration(seconds: 9),
        duration: Duration(seconds: 40),
      ),
    );
    expect(marked.openFailed, isTrue);
    expect(marked.buffering, isFalse);
    expect(marked.position, const Duration(seconds: 9));
    expect(marked.duration, const Duration(seconds: 40));
    expect(PlayerValue.uninitialized.buffered, isEmpty);
    expect(PlayerValue.uninitialized.openFailed, isFalse);
  });
}
