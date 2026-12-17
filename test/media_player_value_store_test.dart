import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_value_store.dart';

void main() {
  test('starts uninitialized; reset clears', () {
    final store = MediaPlayerValueStore();
    expect(store.value.initialized, isFalse);
    store.value = store.value.copyWith(initialized: true, playing: true);
    expect(store.value.initialized, isTrue);
    expect(store.value.playing, isTrue);
    store.reset();
    expect(store.value.initialized, isFalse);
    expect(store.notifier.value.initialized, isFalse);
    store.dispose();
  });

  test('listeners fire on value change', () {
    final store = MediaPlayerValueStore();
    var n = 0;
    store.addListener(() => n++);
    store.value = store.value.copyWith(playing: true);
    expect(n, 1);
    store.removeListener(() => n++);
    store.dispose();
  });
}
