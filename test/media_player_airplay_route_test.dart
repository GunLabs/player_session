import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/player_session.dart';

void main() {
  test('PlayerAirPlayRouteBinding starts detached', () {
    final binding = PlayerAirPlayRouteBinding();
    expect(binding.isAttached, isFalse);
    expect(binding.deviceName, isNull);
    binding.detach(); // no-op safe
  });
}
