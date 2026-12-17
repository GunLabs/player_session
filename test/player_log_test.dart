import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/player_session.dart';

void main() {
  test('error handler receives level, message, error, and stack', () {
    final previous = PlayerLog.handler;
    addTearDown(() => PlayerLog.handler = previous);
    String? level;
    String? message;
    Object? seenError;
    StackTrace? stack;
    PlayerLog.handler =
        (
          String nextLevel,
          String nextMessage, {
          Object? error,
          StackTrace? stackTrace,
        }) {
          level = nextLevel;
          message = nextMessage;
          seenError = error;
          stack = stackTrace;
        };
    final trace = StackTrace.current;
    PlayerLog.error('Source load failed', error: 'boom', stackTrace: trace);
    expect(level, 'error');
    expect(message, 'Source load failed');
    expect(seenError, 'boom');
    expect(stack, same(trace));
  });
}
