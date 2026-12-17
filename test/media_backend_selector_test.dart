import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/backend/media_backend_selector.dart';

void main() {
  const selector = MediaBackendSelector();

  group('MediaBackendSelector', () {
    test('iOS native-friendly paths use system backend', () {
      expect(
        selector.select(sourcePath: '/tmp/a.mp4', isIOS: true),
        MediaPlayerBackend.system,
      );
      expect(
        selector.select(sourcePath: '/tmp/a.MOV', isIOS: true),
        MediaPlayerBackend.system,
      );
      expect(
        selector.select(sourcePath: '/tmp/a.m4v', isIOS: true),
        MediaPlayerBackend.system,
      );
      expect(
        selector.select(sourcePath: 'https://x/y.m3u8', isIOS: true),
        MediaPlayerBackend.system,
      );
    });

    test('iOS non-friendly paths fall back to media_kit', () {
      expect(
        selector.select(sourcePath: '/tmp/a.mkv', isIOS: true),
        MediaPlayerBackend.mediaKit,
      );
      expect(
        selector.select(sourcePath: '/tmp/a.avi', isIOS: true),
        MediaPlayerBackend.mediaKit,
      );
    });

    test('non-iOS always uses media_kit', () {
      expect(
        selector.select(sourcePath: '/tmp/a.mp4', isIOS: false),
        MediaPlayerBackend.mediaKit,
      );
      expect(
        selector.select(sourcePath: '/tmp/a.mkv', isIOS: false),
        MediaPlayerBackend.mediaKit,
      );
    });

    test('isIosNativeFriendly ignores leading dot and case', () {
      expect(selector.isIosNativeFriendly('clip.Mp4'), isTrue);
      expect(selector.isIosNativeFriendly('clip.mkv'), isFalse);
    });

    test('iOS http extension ignores the query string', () {
      expect(
        selector.select(sourcePath: 'https://x/y.m3u8?token=1', isIOS: true),
        MediaPlayerBackend.system,
      );
      expect(
        selector.select(sourcePath: 'https://x/y.mkv?token=1', isIOS: true),
        MediaPlayerBackend.mediaKit,
      );
      expect(
        selector.select(sourcePath: '/tmp/a.mp4', isIOS: true),
        MediaPlayerBackend.system,
      );
    });
  });
}
