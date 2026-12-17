import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('public readme, license, and pubspec match the release contract', () {
    final readme = File('README.md').readAsStringSync();
    for (final fragment in const [
      'PlayerSession',
      'controlsBuilder',
      'AVPlayer',
      'libmpv',
      'mp4',
      'mkv',
      'AirPlay',
      'NSAllowsArbitraryLoads',
      'MIT',
      '0.x',
      'v0.1.0',
    ]) {
      expect(readme.contains(fragment), isTrue, reason: fragment);
    }
    expect(readme.contains('default control'), isFalse);

    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec.contains('publish_to: none'), isTrue);
    expect(pubspec.contains('name: player_session'), isTrue);
    expect(pubspec.contains('path: ^1.9.0'), isTrue);
    expect(pubspec.contains('framework:'), isFalse);

    final license = File('LICENSE').readAsStringSync();
    expect(license.contains('MIT License'), isTrue);
    expect(license.contains('Copyright (c) 2026 GunLabs'), isTrue);

    // 拼接后的里程碑串不出现在本文件里，避免扫描 test/ 时命中自己。
    const milestone = 'gplay 1.0.' '20';
    for (final root in ['lib', 'test']) {
      for (final entity in Directory(root).listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        expect(
          entity.readAsStringSync().contains(milestone),
          isFalse,
          reason: entity.path,
        );
      }
    }
  });
}
