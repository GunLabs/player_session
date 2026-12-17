import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_completion_policy.dart';

void main() {
  test('shouldFireCompletion', () {
    expect(
      MediaPlayerCompletionPolicy.shouldFireCompletion(
        isLoop: false,
        alreadyFired: false,
      ),
      isTrue,
    );
    expect(
      MediaPlayerCompletionPolicy.shouldFireCompletion(
        isLoop: true,
        alreadyFired: false,
      ),
      isFalse,
    );
    expect(
      MediaPlayerCompletionPolicy.shouldFireCompletion(
        isLoop: false,
        alreadyFired: true,
      ),
      isFalse,
    );
  });

  test('shouldMarkCompletionOnEdge', () {
    expect(
      MediaPlayerCompletionPolicy.shouldMarkCompletionOnEdge(
        wasCompleted: false,
        isCompleted: true,
      ),
      isTrue,
    );
    expect(
      MediaPlayerCompletionPolicy.shouldMarkCompletionOnEdge(
        wasCompleted: true,
        isCompleted: true,
      ),
      isFalse,
    );
  });
}
