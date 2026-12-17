import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/backend/media_backend_selector.dart';
import 'package:player_session/src/media_player_surface_policy.dart';

void main() {
  test('shouldUseAvPlayerView requires flag and iOS', () {
    expect(
      MediaPlayerSurfacePolicy.shouldUseAvPlayerView(
        useAvPlayerView: true,
        isIOS: true,
      ),
      isTrue,
    );
    expect(
      MediaPlayerSurfacePolicy.shouldUseAvPlayerView(
        useAvPlayerView: true,
        isIOS: false,
      ),
      isFalse,
    );
  });

  test('isNetworkSource', () {
    expect(MediaPlayerSurfacePolicy.isNetworkSource('https://a/b.mp4'), isTrue);
    expect(MediaPlayerSurfacePolicy.isNetworkSource('http://a/b.mp4'), isTrue);
    expect(MediaPlayerSurfacePolicy.isNetworkSource('/tmp/a.mp4'), isFalse);
  });

  test('isSurfaceReady system vs mediaKit', () {
    expect(
      MediaPlayerSurfacePolicy.isSurfaceReady(
        backend: MediaPlayerBackend.system,
        hasSystemController: true,
        hasMediaKitPlayer: false,
        hasMediaKitVideo: false,
      ),
      isTrue,
    );
    expect(
      MediaPlayerSurfacePolicy.isSurfaceReady(
        backend: MediaPlayerBackend.mediaKit,
        hasSystemController: false,
        hasMediaKitPlayer: true,
        hasMediaKitVideo: true,
      ),
      isTrue,
    );
    expect(
      MediaPlayerSurfacePolicy.isSurfaceReady(
        backend: MediaPlayerBackend.mediaKit,
        hasSystemController: false,
        hasMediaKitPlayer: true,
        hasMediaKitVideo: false,
      ),
      isFalse,
    );
  });

  test('platformViewInitialValue marks initialized', () {
    final v = MediaPlayerSurfacePolicy.platformViewInitialValue(autoPlay: true);
    expect(v.initialized, isTrue);
    expect(v.playing, isTrue);
    expect(v.duration, Duration.zero);
  });

  test('airPlayAvailableAfterSystemOpen only iOS', () {
    expect(
      MediaPlayerSurfacePolicy.airPlayAvailableAfterSystemOpen(isIOS: true),
      isTrue,
    );
    expect(
      MediaPlayerSurfacePolicy.airPlayAvailableAfterSystemOpen(isIOS: false),
      isFalse,
    );
  });
}
