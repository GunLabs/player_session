import 'package:media_kit/media_kit.dart';

/// 拖动进度时的第二路播放。静音，不挂窗口，帧只留在内存里。
///
/// 同一次拖动复用这一路。没有画面控件时 media_kit 默认 vid=no，截图永远是空，
/// 所以打开前把视频轨打开。做不到时返回 null，调用方只显示时间。
final class ScrubFrameGrabber {
  Player? _player;
  String? _path;
  int _epoch = 0;
  Future<void> _chain = Future<void>.value();

  Future<List<int>?> call(String path, Duration position) {
    final int epoch = _epoch;
    final Future<List<int>?> result = _chain.then(
      (_) => _grab(path, position, epoch),
    );
    _chain = result.then((_) {}, onError: (_, _) {});
    return result;
  }

  Future<void> close() async {
    _epoch += 1;
    final Player? player = _player;
    _player = null;
    _path = null;
    final Future<void> pending = _chain;
    _chain = Future<void>.value();
    try {
      await pending;
    } catch (_) {
      // 取帧失败也不要挡住这次关闭。
    }
    await player?.dispose();
  }

  Future<List<int>?> _grab(String path, Duration position, int epoch) async {
    if (epoch != _epoch) return null;
    final Player player = await _playerFor(path, epoch);
    if (epoch != _epoch || !identical(player, _player)) return null;
    await player.seek(position);
    if (epoch != _epoch || !identical(player, _player)) return null;
    return player.screenshot();
  }

  Future<Player> _playerFor(String path, int epoch) async {
    final Player? existing = _player;
    if (existing != null && _path == path && epoch == _epoch) return existing;
    if (existing != null && epoch == _epoch) {
      _player = null;
      _path = null;
      await existing.dispose();
    }
    if (epoch != _epoch) {
      throw StateError('scrub grabber closed');
    }
    MediaKit.ensureInitialized();
    final Player created = Player(
      configuration: const PlayerConfiguration(muted: true),
    );
    if (epoch != _epoch) {
      await created.dispose();
      throw StateError('scrub grabber closed');
    }
    _player = created;
    _path = path;
    try {
      final platform = created.platform;
      if (platform is NativePlayer) {
        await platform.setProperty('vid', 'auto');
      }
      if (epoch != _epoch) {
        throw StateError('scrub grabber closed');
      }
      await created.open(Media(path), play: false);
      if (epoch != _epoch) {
        throw StateError('scrub grabber closed');
      }
      return created;
    } catch (_) {
      if (identical(_player, created)) {
        _player = null;
        _path = null;
        await created.dispose();
      }
      rethrow;
    }
  }
}
