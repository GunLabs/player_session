import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/player_session.dart';
import 'package:player_session/src/media_player_controls_context_factory.dart';

void main() {
  test('build wires callbacks', () {
    var toggled = false;
    final ctx = MediaPlayerControlsContextFactory.build(
      value: PlayerValue.uninitialized,
      isVisible: true,
      togglePlayPause: () => toggled = true,
      seekToFraction: (_) {},
      seekTo: (_) async {},
      setPlaybackSpeed: (_) async {},
      keepControlsVisible: () {},
      temporarilyShowControls: () {},
      hideControls: () {},
      airPlayAvailable: false,
      airPlayDeviceName: null,
      stopPlayback: () async {},
    );
    expect(ctx.isVisible, isTrue);
    ctx.togglePlayPause();
    expect(toggled, isTrue);
  });
}
