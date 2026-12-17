import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_value_forward_policy.dart';

void main() {
  test('shouldForward / microtask deliver', () {
    expect(
      MediaPlayerValueForwardPolicy.shouldForward(
        isDisposed: false,
        hasCallback: true,
      ),
      isTrue,
    );
    expect(
      MediaPlayerValueForwardPolicy.shouldForward(
        isDisposed: true,
        hasCallback: true,
      ),
      isFalse,
    );
    expect(
      MediaPlayerValueForwardPolicy.shouldDeliverInMicrotask(isDisposed: false),
      isTrue,
    );
  });
}
