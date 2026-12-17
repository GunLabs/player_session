import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_lifecycle_policy.dart';

void main() {
  test('post-frame platform-view refresh gate', () {
    expect(
      MediaPlayerLifecyclePolicy.shouldApplyPlatformViewRefreshInPostFrame(
        mounted: true,
        isDisposed: false,
        initialized: true,
      ),
      isTrue,
    );
    expect(
      MediaPlayerLifecyclePolicy.shouldApplyPlatformViewRefreshInPostFrame(
        mounted: false,
        isDisposed: false,
        initialized: true,
      ),
      isFalse,
    );
    expect(
      MediaPlayerLifecyclePolicy.shouldApplyPlatformViewRefreshInPostFrame(
        mounted: true,
        isDisposed: true,
        initialized: true,
      ),
      isFalse,
    );
    expect(
      MediaPlayerLifecyclePolicy.shouldApplyPlatformViewRefreshInPostFrame(
        mounted: true,
        isDisposed: false,
        initialized: false,
      ),
      isFalse,
    );
  });
}
