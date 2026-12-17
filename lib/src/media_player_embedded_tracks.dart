/// 播放中的内嵌音轨 / 字幕轨。不含 media_kit 类型，宿主只拿这组字段。
final class PlayerEmbeddedTrack {
  const PlayerEmbeddedTrack({
    required this.id,
    required this.title,
    required this.language,
    required this.isDefault,
  });

  final String id;
  final String? title;
  final String? language;
  final bool isDefault;
}

final class PlayerEmbeddedTracks {
  const PlayerEmbeddedTracks({
    required this.audio,
    required this.subtitle,
  });

  final List<PlayerEmbeddedTrack> audio;
  final List<PlayerEmbeddedTrack> subtitle;

  static const empty = PlayerEmbeddedTracks(audio: [], subtitle: []);
}
