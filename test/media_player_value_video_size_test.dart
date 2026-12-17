import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:player_session/player_session.dart';
import 'package:player_session/src/video_display_size.dart'
    show
        orientedVideoStorageSize,
        resolveMediaKitVideoDisplaySize,
        resolveMediaKitVideoEncodedSize;

void main() {
  group('PlayerValue.videoSize', () {
    test('uninitialized has no video size', () {
      expect(PlayerValue.uninitialized.videoSize, isNull);
    });

    test('constructor stores video display size', () {
      const value = PlayerValue(
        initialized: true,
        playing: false,
        buffering: false,
        completed: false,
        position: Duration(seconds: 1),
        duration: Duration(seconds: 10),
        videoSize: Size(1920, 1080),
      );

      expect(value.videoSize, const Size(1920, 1080));
    });

    test('copyWith can set and preserve video size', () {
      final sized = PlayerValue.uninitialized.copyWith(
        videoSize: const Size(1080, 1920),
      );
      final preserved = sized.copyWith(playing: true);

      expect(sized.videoSize, const Size(1080, 1920));
      expect(preserved.playing, isTrue);
      expect(preserved.videoSize, const Size(1080, 1920));
    });

    test('copyWith can explicitly clear video size', () {
      final sized = PlayerValue.uninitialized.copyWith(
        videoSize: const Size(1920, 1080),
      );

      final cleared = sized.copyWith(clearVideoSize: true);

      expect(cleared.videoSize, isNull);
    });
  });

  group('resolveMediaKitVideoDisplaySize', () {
    test('uses display width and height when available', () {
      final size = resolveMediaKitVideoDisplaySize(
        const VideoParams(dw: 1920, dh: 1080, w: 1280, h: 720),
      );

      expect(size, const Size(1920, 1080));
    });

    test('falls back to encoded width and display aspect', () {
      final size = resolveMediaKitVideoDisplaySize(
        const VideoParams(w: 1440, h: 1080, aspect: 16 / 9),
      );

      expect(size, const Size(1440, 810));
    });

    test('falls back to encoded width and height', () {
      final size = resolveMediaKitVideoDisplaySize(
        const VideoParams(w: 1080, h: 1920),
      );

      expect(size, const Size(1080, 1920));
    });

    test('falls back to encoded dimensions for invalid display aspects', () {
      final params = <VideoParams>[
        const VideoParams(w: 1440, h: 1080, aspect: 0.0),
        const VideoParams(w: 1440, h: 1080, aspect: -16 / 9),
        const VideoParams(w: 1440, h: 1080, aspect: double.nan),
        const VideoParams(w: 1440, h: 1080, aspect: double.infinity),
      ];

      for (final param in params) {
        expect(resolveMediaKitVideoDisplaySize(param), const Size(1440, 1080));
      }
    });

    test('falls back when only one display dimension is invalid', () {
      expect(
        resolveMediaKitVideoDisplaySize(
          const VideoParams(dw: 1920, w: 1440, h: 1080, aspect: 16 / 9),
        ),
        const Size(1440, 810),
      );
      expect(
        resolveMediaKitVideoDisplaySize(
          const VideoParams(dh: 1080, w: 1440, h: 1080, aspect: 16 / 9),
        ),
        const Size(1440, 810),
      );
      expect(
        resolveMediaKitVideoDisplaySize(
          const VideoParams(dw: 0, dh: 1080, w: 1440, h: 1080),
        ),
        const Size(1440, 1080),
      );
      expect(
        resolveMediaKitVideoDisplaySize(
          const VideoParams(dw: 1920, dh: -1, w: 1440, h: 1080),
        ),
        const Size(1440, 1080),
      );
    });

    test('falls back when display-aspect height is not finite', () {
      final size = resolveMediaKitVideoDisplaySize(
        const VideoParams(w: 1440, h: 1080, aspect: double.minPositive),
      );

      expect(size, const Size(1440, 1080));
    });

    test('returns null for invalid dimensions', () {
      expect(
        resolveMediaKitVideoDisplaySize(const VideoParams(w: 0, h: 720)),
        isNull,
      );
      expect(resolveMediaKitVideoDisplaySize(const VideoParams()), isNull);
    });
  });

  group('resolveMediaKitVideoEncodedSize', () {
    test('prefers encoded width and height over display dimensions', () {
      final size = resolveMediaKitVideoEncodedSize(
        const VideoParams(dw: 1920, dh: 1080, w: 3840, h: 2160),
      );

      expect(size, const Size(3840, 2160));
    });

    test('falls back to display dimensions when encoded size missing', () {
      final size = resolveMediaKitVideoEncodedSize(
        const VideoParams(dw: 1920, dh: 1080),
      );

      expect(size, const Size(1920, 1080));
    });

    test('falls back to encoded width and aspect when height missing', () {
      final size = resolveMediaKitVideoEncodedSize(
        const VideoParams(w: 3840, aspect: 16 / 9),
      );

      expect(size, const Size(3840, 2160));
    });

    test('returns null when no valid dimensions', () {
      expect(
        resolveMediaKitVideoEncodedSize(const VideoParams(w: 0, h: 720)),
        isNull,
      );
      expect(resolveMediaKitVideoEncodedSize(const VideoParams()), isNull);
    });
  });

  group('orientedVideoStorageSize', () {
    test('portrait display stores swapped encoded pixels', () {
      final size = orientedVideoStorageSize(
        const VideoParams(w: 1920, h: 1080, dw: 1080, dh: 1920),
      );

      expect(size, (width: 1080, height: 1920));
    });

    test('portrait 4K keeps the encoded long edge', () {
      final size = orientedVideoStorageSize(
        const VideoParams(w: 3840, h: 2160, dw: 2160, dh: 3840),
      );

      expect(size, (width: 2160, height: 3840));
    });

    test('anamorphic landscape uses the display aspect', () {
      final size = orientedVideoStorageSize(
        const VideoParams(w: 1440, h: 1080, aspect: 16 / 9),
      );

      expect(size, (width: 1440, height: 810));
    });

    test('same orientation within one pixel keeps encoded size', () {
      final size = orientedVideoStorageSize(
        const VideoParams(w: 1920, h: 1080, dw: 1920, dh: 1079),
      );

      expect(size, (width: 1920, height: 1080));
    });

    test('encoded size without display override is unchanged', () {
      final size = orientedVideoStorageSize(
        const VideoParams(w: 1920, h: 1080),
      );

      expect(size, (width: 1920, height: 1080));
    });

    test('scaled display size without encoded pixels is not stored', () {
      expect(
        orientedVideoStorageSize(const VideoParams(dw: 320, dh: 180)),
        isNull,
      );
    });

    test('rotate 90 swaps landscape encoded into portrait storage', () {
      final size = orientedVideoStorageSize(
        const VideoParams(
          w: 1920,
          h: 1080,
          dw: 1920,
          dh: 1080,
          rotate: 90,
        ),
      );

      expect(size, (width: 1080, height: 1920));
    });

    test('rotate 90 on 4K keeps the encoded long edge', () {
      final size = orientedVideoStorageSize(
        const VideoParams(
          w: 3840,
          h: 2160,
          dw: 3840,
          dh: 2160,
          rotate: 90,
        ),
      );

      expect(size, (width: 2160, height: 3840));
    });

    test('rotate 180 keeps landscape storage size', () {
      final size = orientedVideoStorageSize(
        const VideoParams(
          w: 1920,
          h: 1080,
          dw: 1920,
          dh: 1080,
          rotate: 180,
        ),
      );

      expect(size, (width: 1920, height: 1080));
    });

    test('rotate 270 swaps into portrait storage', () {
      final size = orientedVideoStorageSize(
        const VideoParams(
          w: 1920,
          h: 1080,
          dw: 1920,
          dh: 1080,
          rotate: 270,
        ),
      );

      expect(size, (width: 1080, height: 1920));
    });
  });
}
