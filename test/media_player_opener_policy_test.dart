import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_system_opener.dart';

void main() {
  test('MediaPlayerSystemOpener.isNetworkPath', () {
    expect(MediaPlayerSystemOpener.isNetworkPath('https://x/a.mp4'), isTrue);
    expect(MediaPlayerSystemOpener.isNetworkPath('http://x/a.mp4'), isTrue);
    expect(MediaPlayerSystemOpener.isNetworkPath('/tmp/a.mp4'), isFalse);
    expect(MediaPlayerSystemOpener.isNetworkPath('file:///tmp/a.mp4'), isFalse);
  });
}
