import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('MediaBackendSelector stays outside the kit widget file', () {
    final selector = File(
      'lib/src/backend/media_backend_selector.dart',
    ).readAsStringSync();
    final kit = File('lib/src/media_player_kit.dart').readAsStringSync();
    final session = File(
      'lib/src/media_player_session.dart',
    ).readAsStringSync();
    expect(selector.contains('class MediaBackendSelector'), isTrue);
    expect(
      kit.contains("import 'backend/media_backend_selector.dart';"),
      isTrue,
    );
    expect(kit.contains('enum _Backend'), isFalse);
    expect(session.contains('MediaBackendSelector'), isTrue);
  });
}
