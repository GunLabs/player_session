import 'package:flutter/services.dart';

import 'media_player_embedded_tracks.dart';
import 'native_capability_contract.dart';

/// 系统播放器读到的一条内嵌轨。
final class SystemEmbeddedTrackOption {
  const SystemEmbeddedTrackOption({
    required this.index,
    this.title,
    this.language,
    required this.selected,
  });

  final int index;
  final String? title;
  final String? language;
  final bool selected;
}

/// 把系统轨号收成宿主使用的内嵌轨。选中的那条 isDefault 为真。
PlayerEmbeddedTracks systemEmbeddedTracks({
  required List<SystemEmbeddedTrackOption> audio,
  required List<SystemEmbeddedTrackOption> subtitle,
}) {
  return PlayerEmbeddedTracks(
    audio: <PlayerEmbeddedTrack>[
      for (final SystemEmbeddedTrackOption option in audio)
        PlayerEmbeddedTrack(
          id: 'audio:${option.index}',
          title: option.title,
          language: option.language,
          isDefault: option.selected,
        ),
    ],
    subtitle: <PlayerEmbeddedTrack>[
      for (final SystemEmbeddedTrackOption option in subtitle)
        PlayerEmbeddedTrack(
          id: 'subtitle:${option.index}',
          title: option.title,
          language: option.language,
          isDefault: option.selected,
        ),
    ],
  );
}

/// 内嵌轨 id 的种类，对应 `audio:<index>` 与 `subtitle:<index>`。
enum SystemEmbeddedTrackKind { audio, subtitle }

/// 从轨 id 解析出的种类和下标。
final class SystemEmbeddedTrackId {
  const SystemEmbeddedTrackId({required this.kind, required this.index});

  final SystemEmbeddedTrackKind kind;
  final int index;
}

/// 把通道 `list` 的结果图收成内嵌轨。不是图，或没有非负整数 index 的项丢掉。
PlayerEmbeddedTracks parseSystemEmbeddedTracksList(Object? payload) {
  if (payload is! Map) return PlayerEmbeddedTracks.empty;
  return systemEmbeddedTracks(
    audio: _trackOptions(payload['audio']),
    subtitle: _trackOptions(payload['subtitle']),
  );
}

/// 解析 `audio:1` / `subtitle:2`。种类或下标不对时返回 null。
SystemEmbeddedTrackId? parseSystemEmbeddedTrackId(String id) {
  final int colon = id.indexOf(':');
  if (colon <= 0 || colon >= id.length - 1) return null;
  final String rawIndex = id.substring(colon + 1);
  final int? index = int.tryParse(rawIndex);
  if (index == null || index < 0 || '$index' != rawIndex) return null;
  final SystemEmbeddedTrackKind? kind = switch (id.substring(0, colon)) {
    'audio' => SystemEmbeddedTrackKind.audio,
    'subtitle' => SystemEmbeddedTrackKind.subtitle,
    _ => null,
  };
  if (kind == null) return null;
  return SystemEmbeddedTrackId(kind: kind, index: index);
}

List<SystemEmbeddedTrackOption> _trackOptions(Object? raw) {
  if (raw is! List) return const <SystemEmbeddedTrackOption>[];
  final List<SystemEmbeddedTrackOption> options = <SystemEmbeddedTrackOption>[];
  for (final Object? item in raw) {
    if (item is! Map) continue;
    final Object? index = item['index'];
    if (index is! int || index < 0) continue;
    final Object? title = item['title'];
    final Object? language = item['language'];
    options.add(
      SystemEmbeddedTrackOption(
        index: index,
        title: title is String ? title : null,
        language: language is String ? language : null,
        selected: item['selected'] == true,
      ),
    );
  }
  return options;
}

/// 系统播放器上的内嵌轨端口。
abstract interface class SystemEmbeddedTracksPort {
  /// 列出 [playerId] 当前的内嵌音轨和字幕轨。
  Future<PlayerEmbeddedTracks> list(int playerId);

  /// 选中音轨 [id]。失败时返回 false。
  Future<bool> selectAudio(int playerId, String id);

  /// 选中字幕轨。[id] 为空表示关闭字幕，并原样交给实现。
  Future<bool> selectSubtitle(int playerId, String? id);
}

/// 有 media_kit 播放器时只走 media_kit，否则在有 playerId 和端口时走系统端口。
Future<PlayerEmbeddedTracks> readEmbeddedTracksForBackend({
  required bool hasMediaKitPlayer,
  required Future<PlayerEmbeddedTracks> Function() readMediaKit,
  required int? systemPlayerId,
  required SystemEmbeddedTracksPort? system,
}) async {
  if (hasMediaKitPlayer) return readMediaKit();
  final SystemEmbeddedTracksPort? port = system;
  final int? playerId = systemPlayerId;
  if (port == null || playerId == null) return PlayerEmbeddedTracks.empty;
  try {
    return await port.list(playerId);
  } catch (_) {
    return PlayerEmbeddedTracks.empty;
  }
}

/// 有 media_kit 播放器时只走 media_kit。系统端口返回 false 时保持 false。
Future<bool> selectEmbeddedAudioForBackend({
  required bool hasMediaKitPlayer,
  required Future<bool> Function() selectMediaKit,
  required int? systemPlayerId,
  required SystemEmbeddedTracksPort? system,
  required String id,
}) async {
  if (hasMediaKitPlayer) return selectMediaKit();
  final SystemEmbeddedTracksPort? port = system;
  final int? playerId = systemPlayerId;
  if (port == null || playerId == null) return false;
  try {
    return await port.selectAudio(playerId, id);
  } catch (_) {
    return false;
  }
}

/// 有 media_kit 播放器时只走 media_kit。字幕 id 为空时原样交给端口。
Future<bool> selectEmbeddedSubtitleForBackend({
  required bool hasMediaKitPlayer,
  required Future<bool> Function() selectMediaKit,
  required int? systemPlayerId,
  required SystemEmbeddedTracksPort? system,
  required String? id,
}) async {
  if (hasMediaKitPlayer) return selectMediaKit();
  final SystemEmbeddedTracksPort? port = system;
  final int? playerId = systemPlayerId;
  if (port == null || playerId == null) return false;
  try {
    return await port.selectSubtitle(playerId, id);
  } catch (_) {
    return false;
  }
}

/// [MediaPlayerKitNativeChannels.systemTracks] 上的默认端口。
///
/// 插件未注册或载荷格式不对时返回空或 false。
final class SystemEmbeddedTracksChannel implements SystemEmbeddedTracksPort {
  /// [channel] 为空时使用 [MediaPlayerKitNativeChannels.systemTracks]。
  const SystemEmbeddedTracksChannel({MethodChannel? channel})
    : _channel = channel;

  final MethodChannel? _channel;

  static const String _list = 'list';
  static const String _selectAudio = 'selectAudio';
  static const String _selectSubtitle = 'selectSubtitle';

  MethodChannel get _bound =>
      _channel ??
      const MethodChannel(MediaPlayerKitNativeChannels.systemTracks);

  @override
  Future<PlayerEmbeddedTracks> list(int playerId) async {
    final Object? raw = await _invoke(_list, <String, Object?>{
      'playerId': playerId,
    });
    return parseSystemEmbeddedTracksList(raw);
  }

  @override
  Future<bool> selectAudio(int playerId, String id) async {
    final SystemEmbeddedTrackId? parsed = parseSystemEmbeddedTrackId(id);
    if (parsed == null || parsed.kind != SystemEmbeddedTrackKind.audio) {
      return false;
    }
    return _invokeBool(_selectAudio, <String, Object?>{
      'playerId': playerId,
      'id': id,
    });
  }

  @override
  Future<bool> selectSubtitle(int playerId, String? id) async {
    if (id != null && id.isNotEmpty) {
      final SystemEmbeddedTrackId? parsed = parseSystemEmbeddedTrackId(id);
      if (parsed == null || parsed.kind != SystemEmbeddedTrackKind.subtitle) {
        return false;
      }
    }
    return _invokeBool(_selectSubtitle, <String, Object?>{
      'playerId': playerId,
      'id': id,
    });
  }

  /// 插件未注册时吞掉 [MissingPluginException]，其它错误仍向上抛。
  Future<Object?> _invoke(String method, Object? arguments) async {
    try {
      return await _bound.invokeMethod<Object?>(method, arguments);
    } on MissingPluginException {
      return null;
    }
  }

  Future<bool> _invokeBool(String method, Object? arguments) async {
    final Object? raw = await _invoke(method, arguments);
    if (raw is bool) return raw;
    return false;
  }
}
