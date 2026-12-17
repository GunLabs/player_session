import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_init_policy.dart';

void main() {
  test('init policies', () {
    expect(MediaPlayerInitPolicy.shouldAttachAirPlayRoute(isIOS: true), isTrue);
    expect(
      MediaPlayerInitPolicy.shouldAttachAirPlayRoute(isIOS: false),
      isFalse,
    );
    expect(
      MediaPlayerInitPolicy.shouldSetStateOnAirPlayDeviceChange(mounted: true),
      isTrue,
    );
  });
}
