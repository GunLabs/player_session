import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/player_session.dart';

void main() {
  test('network mediaUri keeps the original string', () {
    expect(
      PlayerOpenUri.mediaUri(
        'https://user:pass@cdn.example/a.mp4?token=1',
      ),
      'https://user:pass@cdn.example/a.mp4?token=1',
    );
  });

  test('network log label keeps only scheme and host', () {
    expect(
      PlayerOpenUri.logLabel(
        'https://user:pass@cdn.example/a.mp4?token=1',
      ),
      'https://cdn.example',
    );
    expect(PlayerOpenUri.logLabel('/tmp/a.mp4'), '/tmp/a.mp4');
  });

  test('filesystem path is not a network source', () {
    expect(PlayerOpenUri.isNetwork('/tmp/a.mkv'), isFalse);
    expect(PlayerOpenUri.isNetwork('https://cdn.example/a.mkv'), isTrue);
    expect(PlayerOpenUri.isNetwork('http://cdn.example/a.mp4'), isTrue);
  });

  test('local mediaUri is a file URI', () {
    expect(
      PlayerOpenUri.mediaUri('/tmp/a.mp4'),
      Uri.file('/tmp/a.mp4').toString(),
    );
    expect(
      PlayerOpenUri.mediaUri('/tmp/a.mp4').startsWith('file:'),
      isTrue,
    );
  });
}
