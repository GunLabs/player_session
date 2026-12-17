import 'package:flutter/foundation.dart';

import 'media_player_value.dart';

/// 播放器 [PlayerValue] 的 ValueNotifier 槽位（与 Widget State 解耦）。
///
/// open / listener / build 经 [value] 读写；dispose 时释放 notifier。
final class MediaPlayerValueStore {
  final ValueNotifier<PlayerValue> notifier =
      ValueNotifier<PlayerValue>(PlayerValue.uninitialized);

  PlayerValue get value => notifier.value;

  set value(PlayerValue next) {
    notifier.value = next;
  }

  void reset() {
    notifier.value = PlayerValue.uninitialized;
  }

  void addListener(VoidCallback listener) {
    notifier.addListener(listener);
  }

  void removeListener(VoidCallback listener) {
    notifier.removeListener(listener);
  }

  void dispose() {
    notifier.dispose();
  }
}
