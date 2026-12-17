import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/backend/media_backend_selector.dart';
import 'package:player_session/src/media_player_open_state.dart';
import 'package:player_session/src/media_player_session.dart';

void main() {
  test('applyPlanFlags writes backend and view flags', () {
    MediaPlayerBackend? backend;
    bool? platformView;
    bool? avView;
    final plan = MediaPlayerSession().planOpen(
      sourcePath: '/tmp/a.mp4',
      isIOS: false,
      preferPlatformViewOnIOS: false,
      enableAvPlayerView: false,
    );
    MediaPlayerOpenState.applyPlanFlags(
      plan,
      setBackend: (b) => backend = b,
      setUsePlatformView: (v) => platformView = v,
      setUseAvPlayerView: (v) => avView = v,
    );
    expect(backend, plan.backend);
    expect(platformView, plan.usePlatformViewForSystemPlayer);
    expect(avView, plan.useAvPlayerView);
  });
}
