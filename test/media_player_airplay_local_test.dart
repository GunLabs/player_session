import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_airplay_local.dart';

void main() {
  test('prepareAvPlayerUrl network stores future without starting server', () async {
    final support = MediaPlayerAirPlayLocalSupport(onLog: (_) {});
    final Future<String?> future = support.prepareAvPlayerUrl(
      sourcePath: 'https://example.com/a.mp4',
      isNetwork: true,
    );
    expect(support.avPlayerUrlFuture, same(future));
    expect(await future, 'https://example.com/a.mp4');
    support.clearUrlFuture();
    expect(support.avPlayerUrlFuture, isNull);
  });

  test('ensureAvPlayerUrl reuses existing future', () async {
    final support = MediaPlayerAirPlayLocalSupport(onLog: (_) {});
    final first = support.prepareAvPlayerUrl(
      sourcePath: 'https://example.com/a.mp4',
      isNetwork: true,
    );
    final second = support.ensureAvPlayerUrl(
      sourcePath: 'https://example.com/b.mp4',
      isNetwork: true,
    );
    expect(second, same(first));
  });

  test('dispose clears future', () async {
    final support = MediaPlayerAirPlayLocalSupport(onLog: (_) {});
    await support.prepareAvPlayerUrl(
      sourcePath: 'https://example.com/a.mp4',
      isNetwork: true,
    );
    await support.dispose();
    expect(support.avPlayerUrlFuture, isNull);
  });
}
