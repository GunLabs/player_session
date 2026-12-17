import 'package:flutter/foundation.dart';

/// 一段已缓冲的媒体时间。
@immutable
class PlayerBufferSpan {
  const PlayerBufferSpan({required this.start, required this.end});

  final Duration start;
  final Duration end;

  @override
  bool operator ==(Object other) {
    return other is PlayerBufferSpan &&
        other.start == start &&
        other.end == end;
  }

  @override
  int get hashCode => Object.hash(start, end);
}
