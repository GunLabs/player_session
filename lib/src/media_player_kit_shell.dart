import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'media_player_controls.dart';
import 'media_player_value.dart';

/// 播放器视频层 + 控件叠层壳（无后端所有权）。
///
/// [PlayerSession] State 注入 value listenable 与 controls context。
/// 视觉叠层（scrim / 默认控件）由宿主通过 [controlsBuilder] 自行注入；
/// kit 不再提供任何视觉预设。
class PlayerSessionShell extends StatelessWidget {
  const PlayerSessionShell({
    super.key,
    required this.valueListenable,
    required this.videoWidget,
    required this.controlsContextFor,
    required this.controlsBuilder,
    required this.onToggleControlsVisibility,
    this.beforeFirstFrame,
  });

  final ValueListenable<PlayerValue> valueListenable;
  final Widget videoWidget;
  final PlayerControlsContext Function(PlayerValue value)
  controlsContextFor;
  final PlayerControlsBuilder controlsBuilder;
  final void Function() onToggleControlsVisibility;

  /// 第一帧出来之前的宿主画面。缺省是进度圈。
  final Widget? beforeFirstFrame;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<PlayerValue>(
      valueListenable: valueListenable,
      builder: (context, value, _) {
        if (!value.initialized) {
          return beforeFirstFrame ??
              const Center(child: CircularProgressIndicator());
        }

        final PlayerControlsContext controlsContext = controlsContextFor(
          value,
        );

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: onToggleControlsVisibility,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(child: videoWidget),
              Positioned.fill(child: controlsBuilder(context, controlsContext)),
            ],
          ),
        );
      },
    );
  }
}
