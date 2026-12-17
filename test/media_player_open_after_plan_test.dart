import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_open_after_plan.dart';

void main() {
  test('open after plan', () {
    expect(
      MediaPlayerOpenAfterPlan.plan(shouldDisposeIfUnmounted: true),
      MediaPlayerOpenAfterAction.disposeOpenedAndReturn,
    );
    expect(
      MediaPlayerOpenAfterPlan.plan(shouldDisposeIfUnmounted: false),
      MediaPlayerOpenAfterAction.attachAndPresent,
    );
    expect(MediaPlayerOpenAfterPlan.shouldShowControls(autoPlay: true), isTrue);
    expect(MediaPlayerOpenAfterPlan.shouldSetState(mounted: false), isFalse);
  });
}
