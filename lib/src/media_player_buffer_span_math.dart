import 'media_player_buffer_spans.dart';

/// 把播放器上报的缓冲换成本地时间段。
abstract final class MediaPlayerBufferSpans {
  /// [end] 是缓冲终点的绝对时间，不是领先播放位置的秒数。
  static List<PlayerBufferSpan> fromAbsoluteEnd({
    required Duration position,
    required Duration end,
  }) {
    if (end <= position) return const <PlayerBufferSpan>[];
    return <PlayerBufferSpan>[
      PlayerBufferSpan(start: position, end: end),
    ];
  }

  /// 丢掉终点不大于起点的段，其余按原顺序保留。
  static List<PlayerBufferSpan> fromRanges(
    List<({Duration start, Duration end})> ranges,
  ) {
    return <PlayerBufferSpan>[
      for (final ({Duration start, Duration end}) range in ranges)
        if (range.end > range.start)
          PlayerBufferSpan(start: range.start, end: range.end),
    ];
  }
}
