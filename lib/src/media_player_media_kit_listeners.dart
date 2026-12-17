import 'dart:async';

import 'package:media_kit/media_kit.dart';

import 'media_player_buffer_span_math.dart';
import 'media_player_open_failure.dart';
import 'media_player_value.dart';
import 'video_display_size.dart';

/// media_kit Player 流订阅装配（无 Widget）。
///
/// 将 position/duration/playing/buffering/buffer/videoParams/completed 写入 [writeValue]；
/// UI 副作用（控件显隐 / completion callback）经回调注入。
abstract final class MediaPlayerMediaKitListeners {
  static void attach({
    required Player player,
    required List<StreamSubscription<dynamic>> subscriptions,
    required PlayerValue Function() readValue,
    required void Function(PlayerValue next) writeValue,
    required void Function() onPlaying,
    required void Function() onPausedOrKeepVisible,
    required bool Function() isLoop,
    required bool Function() hasFiredCompletion,
    required void Function() markCompletionFired,
    required void Function() clearCompletionFired,
    required void Function() onPlaybackCompleted,
    required bool isNetwork,
    required bool Function() isCurrent,
  }) {
    var restarting = false;
    subscriptions
      ..add(
        player.stream.position.listen((position) {
          writeValue(readValue().copyWith(position: position));
        }),
      )
      ..add(
        player.stream.duration.listen((duration) {
          writeValue(
            MediaPlayerOpenFailure.applyKnownDuration(
              current: readValue(),
              duration: duration,
            ),
          );
        }),
      )
      ..add(
        player.stream.playing.listen((playing) {
          writeValue(readValue().copyWith(playing: playing));
          if (playing) {
            onPlaying();
          } else {
            onPausedOrKeepVisible();
          }
        }),
      )
      ..add(
        player.stream.buffering.listen((buffering) {
          writeValue(readValue().copyWith(buffering: buffering));
        }),
      )
      ..add(
        player.stream.buffer.listen((buffer) {
          final PlayerValue current = readValue();
          writeValue(
            current.copyWith(
              buffered: MediaPlayerBufferSpans.fromAbsoluteEnd(
                position: current.position,
                end: buffer,
              ),
            ),
          );
        }),
      )
      ..add(
        player.stream.videoParams.listen((params) {
          final size = resolveMediaKitVideoDisplaySize(params);
          if (size == null) return;
          writeValue(readValue().copyWith(videoSize: size));
        }),
      )
      ..add(
        player.stream.completed.listen((completed) {
          writeValue(readValue().copyWith(completed: completed));
          if (completed) {
            onPausedOrKeepVisible();
            if (isLoop()) {
              if (!restarting) {
                restarting = true;
                unawaited(() async {
                  try {
                    await player.seek(Duration.zero);
                    await player.play();
                  } catch (_) {
                    restarting = false;
                  }
                }());
              }
            } else if (!hasFiredCompletion()) {
              markCompletionFired();
              onPlaybackCompleted();
            }
          } else {
            clearCompletionFired();
            restarting = false;
          }
        }),
      )
      // media_kit 1.2.6：NativePlayer.open 在 loadlist 后返回。
      // HTTP/TLS 失败进 stream.error，不抛 open()。不记录 error 原文，以免带上地址。
      ..add(
        player.stream.error.listen((_) {
          writeValue(
            MediaPlayerOpenFailure.applyEngineError(
              current: readValue(),
              generationCurrent: isCurrent(),
              isNetwork: isNetwork,
            ),
          );
        }),
      );
  }
}
