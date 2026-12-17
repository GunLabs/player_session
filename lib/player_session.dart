/// 媒体播放器库的对外入口。
///
/// 主要导出 [PlayerSession] 组件及相关上下文，方便宿主应用直接引用。
// ignore: unnecessary_library_name
library player_session;

export 'src/player_log.dart';
export 'src/media_player_controls.dart';
export 'src/media_player_kit.dart';
export 'src/media_player_kit_controller.dart';
export 'src/media_player_kit_shell.dart';
export 'src/media_player_value.dart';
export 'src/media_player_airplay_route.dart';
export 'src/media_player_open_uri.dart';
export 'src/media_player_buffer_spans.dart';
export 'src/media_player_embedded_tracks.dart';
export 'src/media_player_formats.dart';
export 'src/media_metadata_probe.dart';
export 'src/scrub_frame_grabber.dart';
export 'src/system_cast_session.dart';
