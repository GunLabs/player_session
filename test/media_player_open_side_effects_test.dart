import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_open_side_effects.dart';

void main() {
  test('open side-effect setState gates', () {
    expect(
      MediaPlayerOpenSideEffects.shouldSetStateAfterSystemOpen(mounted: true),
      isTrue,
    );
    expect(
      MediaPlayerOpenSideEffects.shouldSetStateAfterMediaKitOpen(
        mounted: false,
      ),
      isFalse,
    );
    expect(
      MediaPlayerOpenSideEffects.shouldTemporarilyShowControls(autoPlay: true),
      isTrue,
    );
  });
}
