import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_widget_policy.dart';

void main() {
  test('reload source / loop / rebind', () {
    expect(
      MediaPlayerWidgetPolicy.shouldReloadSource(
        previousPath: '/a',
        nextPath: '/b',
      ),
      isTrue,
    );
    expect(
      MediaPlayerWidgetPolicy.shouldReloadSource(
        previousPath: '/a',
        nextPath: '/a',
      ),
      isFalse,
    );
    expect(
      MediaPlayerWidgetPolicy.shouldUpdateLoopMode(
        previousLoop: false,
        nextLoop: true,
      ),
      isTrue,
    );
    final a = Object();
    final b = Object();
    expect(
      MediaPlayerWidgetPolicy.shouldRebindController(
        previousController: a,
        nextController: b,
      ),
      isTrue,
    );
    expect(
      MediaPlayerWidgetPolicy.shouldRebindController(
        previousController: a,
        nextController: a,
      ),
      isFalse,
    );
  });

  test('open defaults', () {
    expect(MediaPlayerWidgetPolicy.shouldShowControlsOnOpen(), isTrue);
    expect(MediaPlayerWidgetPolicy.shouldClearCompletionFiredOnOpen(), isTrue);
  });
}
