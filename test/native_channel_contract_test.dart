import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('native channel and method names stay on the shipped contract', () {
    final source = File(
      'lib/src/native_capability_contract.dart',
    ).readAsStringSync();
    for (final channel in const [
      'media_player_kit/airplay',
      'media_player_kit/airplay_events',
      'media_player_kit/system_cast',
      'media_player_kit/system_tracks',
    ]) {
      expect(source, contains("'$channel'"));
    }
    for (final method in const [
      'getCurrentRouteName',
      'open',
      'getPositionMs',
      'setRate',
      'setVolume',
      'teardown',
      'showRoutePicker',
      'hasActivePlayer',
    ]) {
      expect(source, contains("'$method'"));
    }
    expect(source.contains('player_session/'), isFalse);
  });
}
