import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_controls_visibility_policy.dart';

void main() {
  test('canUpdate / shouldScheduleHide / toggle', () {
    expect(
      MediaPlayerControlsVisibilityPolicy.canUpdate(
        mounted: true,
        isDisposed: false,
      ),
      isTrue,
    );
    expect(
      MediaPlayerControlsVisibilityPolicy.shouldScheduleHide(
        mounted: true,
        isDisposed: false,
        playing: true,
      ),
      isTrue,
    );
    expect(
      MediaPlayerControlsVisibilityPolicy.shouldScheduleHide(
        mounted: true,
        isDisposed: false,
        playing: false,
      ),
      isFalse,
    );
    expect(
      MediaPlayerControlsVisibilityPolicy.shouldHideOnToggle(
        currentlyVisible: true,
      ),
      isTrue,
    );
    expect(
      MediaPlayerControlsVisibilityPolicy.shouldHideOnToggle(
        currentlyVisible: false,
      ),
      isFalse,
    );
  });
}
