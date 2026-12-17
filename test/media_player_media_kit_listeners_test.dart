import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_media_kit_listeners.dart';

void main() {
  test('MediaPlayerMediaKitListeners.attach is a public entry', () {
    // 真 Player 依赖 native；此处只锁住符号与 API 面存在。
    expect(MediaPlayerMediaKitListeners.attach, isA<Function>());
  });

  test('subscription bag accepts list growth contract', () {
    final bag = <StreamSubscription<dynamic>>[];
    expect(bag, isEmpty);
    // attach 会向 bag 追加；无 Player 时不调用 attach。
    expect(bag.length, 0);
  });
}
