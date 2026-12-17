import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/player_session.dart';

void main() {
  test('不是本机播放器时不读章节', () async {
    expect(await readMpvChapterList(null), isNull);
  });
}
