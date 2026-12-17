import 'package:flutter/foundation.dart';

import 'media_player_controls.dart';
import 'media_player_value.dart';

/// 组装 [PlayerControlsContext]（#6 / D-11，无 Widget）。
abstract final class MediaPlayerControlsContextFactory {
  static PlayerControlsContext build({
    required PlayerValue value,
    required bool isVisible,
    required VoidCallback togglePlayPause,
    VoidCallback? play,
    required ValueChanged<double> seekToFraction,
    required Future<void> Function(Duration position) seekTo,
    required Future<void> Function(double speed) setPlaybackSpeed,
    required VoidCallback keepControlsVisible,
    required VoidCallback temporarilyShowControls,
    required VoidCallback hideControls,
    required bool airPlayAvailable,
    required String? airPlayDeviceName,
    required Future<void> Function() stopPlayback,
  }) {
    return PlayerControlsContext(
      value: value,
      isVisible: isVisible,
      togglePlayPause: togglePlayPause,
      play: play,
      seekToFraction: seekToFraction,
      seekTo: seekTo,
      setPlaybackSpeed: setPlaybackSpeed,
      keepControlsVisible: keepControlsVisible,
      temporarilyShowControls: temporarilyShowControls,
      hideControls: hideControls,
      airPlayAvailable: airPlayAvailable,
      airPlayDeviceName: airPlayDeviceName,
      stopPlayback: stopPlayback,
    );
  }
}
