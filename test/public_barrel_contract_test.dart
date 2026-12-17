import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('barrel exports only the host-facing libraries', () {
    final exports = _exportLines(File('lib/player_session.dart'));
    expect(exports, _expectedExports);
    for (final line in exports) {
      expect(line.contains(' show '), isFalse);
      expect(line.contains(' hide '), isFalse);
    }
  });

  test('controlsBuilder stays required under the public controls name', () {
    final source = File('lib/src/media_player_kit.dart').readAsStringSync();
    expect(source.contains('required this.controlsBuilder'), isTrue);
    expect(source.contains('MediaPlayerControlsBuilder'), isFalse);
  });

  test('exported libraries declare only the public names', () {
    for (final entry in _allowedPublicNames.entries) {
      final names = _publicDeclarationNames(File('lib/${entry.key}'));
      expect(names, entry.value, reason: entry.key);
    }
  });
}

const _expectedExports = <String>[
  "export 'src/player_log.dart';",
  "export 'src/media_player_controls.dart';",
  "export 'src/media_player_kit.dart';",
  "export 'src/media_player_kit_controller.dart';",
  "export 'src/media_player_kit_shell.dart';",
  "export 'src/media_player_value.dart';",
  "export 'src/media_player_airplay_route.dart';",
  "export 'src/media_player_open_uri.dart';",
  "export 'src/media_player_buffer_spans.dart';",
  "export 'src/media_player_embedded_tracks.dart';",
  "export 'src/media_player_formats.dart';",
  "export 'src/media_metadata_probe.dart';",
  "export 'src/scrub_frame_grabber.dart';",
  "export 'src/system_cast_session.dart';",
];

const _allowedPublicNames = <String, Set<String>>{
  'src/player_log.dart': {'PlayerLogHandler', 'PlayerLog'},
  'src/media_player_controls.dart': {
    'PlayerControlsBuilder',
    'PlayerControlsContext',
  },
  'src/media_player_kit.dart': {'PlayerSession'},
  'src/media_player_kit_controller.dart': {'PlayerSessionController'},
  'src/media_player_kit_shell.dart': {'PlayerSessionShell'},
  'src/media_player_value.dart': {'PlayerValue'},
  'src/media_player_airplay_route.dart': {'PlayerAirPlayRouteBinding'},
  'src/media_player_open_uri.dart': {'PlayerOpenUri'},
  'src/media_player_buffer_spans.dart': {'PlayerBufferSpan'},
  'src/media_player_embedded_tracks.dart': {
    'PlayerEmbeddedTrack',
    'PlayerEmbeddedTracks',
  },
  'src/media_player_formats.dart': {'PlayerSupportedFormats'},
  'src/media_metadata_probe.dart': {
    'VideoImportProbeResult',
    'VideoImportProbeDetails',
    'MediaMetadataProbe',
  },
  'src/scrub_frame_grabber.dart': {'ScrubFrameGrabber'},
  'src/system_cast_session.dart': {
    'SystemCastOpenRequest',
    'SystemCastSession',
  },
};

final _declaration = RegExp(
  r'^(?:typedef|(?:abstract\s+(?:final\s+|interface\s+)?)?(?:base\s+|sealed\s+|final\s+)?class|enum|mixin|extension)\s+([A-Za-z_][A-Za-z0-9_]*)',
);

List<String> _exportLines(File file) {
  return file
      .readAsLinesSync()
      .map((line) => line.trim())
      .where((line) => line.startsWith('export '))
      .toList();
}

Set<String> _publicDeclarationNames(File file) {
  return file
      .readAsLinesSync()
      .map(_declaration.firstMatch)
      .whereType<RegExpMatch>()
      .map((match) => match.group(1)!)
      .where((name) => !name.startsWith('_'))
      .toSet();
}
