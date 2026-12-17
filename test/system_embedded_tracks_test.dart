import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_embedded_tracks.dart';
import 'package:player_session/src/native_capability_contract.dart';
import 'package:player_session/src/system_embedded_tracks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('选中的音轨 index 1 使用 audio:1 且为默认', () {
    final PlayerEmbeddedTracks tracks = systemEmbeddedTracks(
      audio: const <SystemEmbeddedTrackOption>[
        SystemEmbeddedTrackOption(
          index: 0,
          title: '主音轨',
          language: 'zh',
          selected: false,
        ),
        SystemEmbeddedTrackOption(
          index: 1,
          title: '评论',
          language: 'en',
          selected: true,
        ),
      ],
      subtitle: const <SystemEmbeddedTrackOption>[
        SystemEmbeddedTrackOption(
          index: 2,
          title: '中文',
          language: 'zh',
          selected: true,
        ),
      ],
    );

    expect(tracks.audio[1].id, 'audio:1');
    expect(tracks.audio[1].isDefault, isTrue);
    expect(tracks.audio[1].title, '评论');
    expect(tracks.audio[1].language, 'en');
    expect(tracks.audio.first.id, 'audio:0');
    expect(tracks.audio.first.isDefault, isFalse);
    expect(tracks.subtitle.single.id, 'subtitle:2');
    expect(tracks.subtitle.single.isDefault, isTrue);
  });

  test('系统轨通道名固定', () {
    expect(
      MediaPlayerKitNativeChannels.systemTracks,
      'media_player_kit/system_tracks',
    );
  });

  group('readEmbeddedTracksForBackend', () {
    test('有 media_kit 播放器时只读 media_kit', () async {
      final _FakeSystemTracks port = _FakeSystemTracks();
      var mediaKitReads = 0;
      const PlayerEmbeddedTracks fromKit = PlayerEmbeddedTracks(
        audio: <PlayerEmbeddedTrack>[
          PlayerEmbeddedTrack(
            id: 'kit-a',
            title: null,
            language: null,
            isDefault: false,
          ),
        ],
        subtitle: <PlayerEmbeddedTrack>[],
      );

      final PlayerEmbeddedTracks result =
          await readEmbeddedTracksForBackend(
            hasMediaKitPlayer: true,
            readMediaKit: () async {
              mediaKitReads++;
              return fromKit;
            },
            systemPlayerId: 3,
            system: port,
          );

      expect(result, same(fromKit));
      expect(mediaKitReads, 1);
      expect(port.listCalls, 0);
    });

    test('没有 media_kit 且有 playerId 时只问系统端口', () async {
      final PlayerEmbeddedTracks listed = PlayerEmbeddedTracks(
        audio: const <PlayerEmbeddedTrack>[
          PlayerEmbeddedTrack(
            id: 'audio:1',
            title: null,
            language: null,
            isDefault: true,
          ),
        ],
        subtitle: const <PlayerEmbeddedTrack>[],
      );
      final _FakeSystemTracks port = _FakeSystemTracks(listResult: listed);
      var mediaKitReads = 0;

      final PlayerEmbeddedTracks result =
          await readEmbeddedTracksForBackend(
            hasMediaKitPlayer: false,
            readMediaKit: () async {
              mediaKitReads++;
              return PlayerEmbeddedTracks.empty;
            },
            systemPlayerId: 8,
            system: port,
          );

      expect(result, same(listed));
      expect(mediaKitReads, 0);
      expect(port.listCalls, 1);
      expect(port.lastListPlayerId, 8);
    });

    test('系统端口为空或抛出时返回空列表', () async {
      var mediaKitReads = 0;
      Future<PlayerEmbeddedTracks> readMediaKit() async {
        mediaKitReads++;
        return PlayerEmbeddedTracks.empty;
      }

      final PlayerEmbeddedTracks missing =
          await readEmbeddedTracksForBackend(
            hasMediaKitPlayer: false,
            readMediaKit: readMediaKit,
            systemPlayerId: 8,
            system: null,
          );
      final _FakeSystemTracks port = _FakeSystemTracks(
        listError: StateError('channel'),
      );
      final PlayerEmbeddedTracks thrown =
          await readEmbeddedTracksForBackend(
            hasMediaKitPlayer: false,
            readMediaKit: readMediaKit,
            systemPlayerId: 8,
            system: port,
          );

      expect(missing, PlayerEmbeddedTracks.empty);
      expect(thrown.audio, isEmpty);
      expect(thrown.subtitle, isEmpty);
      expect(mediaKitReads, 0);
      expect(port.listCalls, 1);
    });

    test('没有 playerId 时不调用系统端口', () async {
      final _FakeSystemTracks port = _FakeSystemTracks();
      var mediaKitReads = 0;

      final PlayerEmbeddedTracks result =
          await readEmbeddedTracksForBackend(
            hasMediaKitPlayer: false,
            readMediaKit: () async {
              mediaKitReads++;
              return PlayerEmbeddedTracks.empty;
            },
            systemPlayerId: null,
            system: port,
          );

      expect(result, PlayerEmbeddedTracks.empty);
      expect(mediaKitReads, 0);
      expect(port.listCalls, 0);
    });
  });

  group('selectEmbeddedAudioForBackend', () {
    test('media_kit 路径不碰系统端口', () async {
      final _FakeSystemTracks port = _FakeSystemTracks();
      var mediaKitSelects = 0;

      final bool result = await selectEmbeddedAudioForBackend(
        hasMediaKitPlayer: true,
        selectMediaKit: () async {
          mediaKitSelects++;
          return true;
        },
        systemPlayerId: 3,
        system: port,
        id: 'audio:1',
      );

      expect(result, isTrue);
      expect(mediaKitSelects, 1);
      expect(port.audioCalls, 0);
    });

    test('系统路径调用 selectAudio', () async {
      final _FakeSystemTracks port = _FakeSystemTracks(audioResult: true);
      var mediaKitSelects = 0;

      final bool result = await selectEmbeddedAudioForBackend(
        hasMediaKitPlayer: false,
        selectMediaKit: () async {
          mediaKitSelects++;
          return false;
        },
        systemPlayerId: 5,
        system: port,
        id: 'audio:1',
      );

      expect(result, isTrue);
      expect(mediaKitSelects, 0);
      expect(port.audioCalls, 1);
      expect(port.lastAudioPlayerId, 5);
      expect(port.lastAudioId, 'audio:1');
    });

    test('系统端口返回 false 时保持 false，且不改走 media_kit', () async {
      final _FakeSystemTracks port = _FakeSystemTracks(audioResult: false);
      var mediaKitSelects = 0;

      final bool result = await selectEmbeddedAudioForBackend(
        hasMediaKitPlayer: false,
        selectMediaKit: () async {
          mediaKitSelects++;
          return true;
        },
        systemPlayerId: 5,
        system: port,
        id: 'audio:0',
      );

      expect(result, isFalse);
      expect(mediaKitSelects, 0);
      expect(port.audioCalls, 1);
    });

    test('系统端口抛出时返回 false', () async {
      final _FakeSystemTracks port = _FakeSystemTracks(
        audioError: StateError('channel'),
      );

      final bool result = await selectEmbeddedAudioForBackend(
        hasMediaKitPlayer: false,
        selectMediaKit: () async => true,
        systemPlayerId: 5,
        system: port,
        id: 'audio:0',
      );

      expect(result, isFalse);
      expect(port.audioCalls, 1);
    });
  });

  group('selectEmbeddedSubtitleForBackend', () {
    test('media_kit 路径不碰系统端口', () async {
      final _FakeSystemTracks port = _FakeSystemTracks();
      var mediaKitSelects = 0;

      final bool result = await selectEmbeddedSubtitleForBackend(
        hasMediaKitPlayer: true,
        selectMediaKit: () async {
          mediaKitSelects++;
          return true;
        },
        systemPlayerId: 3,
        system: port,
        id: 'subtitle:1',
      );

      expect(result, isTrue);
      expect(mediaKitSelects, 1);
      expect(port.subtitleCalls, 0);
    });

    test('系统路径调用 selectSubtitle，空 id 原样传递', () async {
      final _FakeSystemTracks port = _FakeSystemTracks(subtitleResult: true);
      var mediaKitSelects = 0;

      final bool result = await selectEmbeddedSubtitleForBackend(
        hasMediaKitPlayer: false,
        selectMediaKit: () async {
          mediaKitSelects++;
          return false;
        },
        systemPlayerId: 6,
        system: port,
        id: null,
      );

      expect(result, isTrue);
      expect(mediaKitSelects, 0);
      expect(port.subtitleCalls, 1);
      expect(port.lastSubtitlePlayerId, 6);
      expect(port.subtitleIds, <String?>[null]);
    });

    test('系统端口返回 false 时保持 false，且不改走 media_kit', () async {
      final _FakeSystemTracks port = _FakeSystemTracks(subtitleResult: false);
      var mediaKitSelects = 0;

      final bool result = await selectEmbeddedSubtitleForBackend(
        hasMediaKitPlayer: false,
        selectMediaKit: () async {
          mediaKitSelects++;
          return true;
        },
        systemPlayerId: 6,
        system: port,
        id: 'subtitle:2',
      );

      expect(result, isFalse);
      expect(mediaKitSelects, 0);
      expect(port.subtitleIds, <String?>['subtitle:2']);
    });
  });

  test('通道缺失时默认端口返回空或 false', () async {
    final SystemEmbeddedTracksChannel port = SystemEmbeddedTracksChannel(
      channel: const MethodChannel(MediaPlayerKitNativeChannels.systemTracks),
    );

    final PlayerEmbeddedTracks listed = await port.list(1);
    expect(listed.audio, isEmpty);
    expect(listed.subtitle, isEmpty);
    expect(await port.selectAudio(1, 'audio:0'), isFalse);
    expect(await port.selectSubtitle(1, null), isFalse);
  });

  test('通道 list 结果图解析成 audio:0 与 subtitle:2', () {
    final PlayerEmbeddedTracks tracks = parseSystemEmbeddedTracksList(
      <Object?, Object?>{
        'audio': <Object?>[
          <Object?, Object?>{
            'index': 0,
            'title': 'English',
            'language': 'en',
            'selected': true,
          },
        ],
        'subtitle': <Object?>[
          <Object?, Object?>{
            'index': 2,
            'title': null,
            'language': 'zh',
            'selected': false,
          },
        ],
      },
    );

    expect(tracks.audio.single.id, 'audio:0');
    expect(tracks.audio.single.isDefault, isTrue);
    expect(tracks.audio.single.title, 'English');
    expect(tracks.audio.single.language, 'en');
    expect(tracks.subtitle.single.id, 'subtitle:2');
    expect(tracks.subtitle.single.isDefault, isFalse);
    expect(tracks.subtitle.single.title, isNull);
    expect(tracks.subtitle.single.language, 'zh');
  });

  test('缺 index 的项丢掉', () {
    final PlayerEmbeddedTracks tracks = parseSystemEmbeddedTracksList(
      <String, Object?>{
        'audio': <Object?>[
          <String, Object?>{
            'title': 'English',
            'language': 'en',
            'selected': true,
          },
          <String, Object?>{
            'index': 1,
            'title': 'Commentary',
            'language': 'en',
            'selected': false,
          },
        ],
        'subtitle': <Object?>[
          <String, Object?>{'language': 'zh', 'selected': false},
        ],
      },
    );

    expect(tracks.audio.single.id, 'audio:1');
    expect(tracks.audio.single.isDefault, isFalse);
    expect(tracks.subtitle, isEmpty);
  });

  test('selectAudio 的 id audio:1 解析成种类 audio、index 1', () {
    final SystemEmbeddedTrackId? parsed = parseSystemEmbeddedTrackId('audio:1');

    expect(parsed, isNotNull);
    expect(parsed!.kind, SystemEmbeddedTrackKind.audio);
    expect(parsed.index, 1);
  });

  test('subtitle: 以外的 id 解析失败', () {
    expect(parseSystemEmbeddedTrackId('subtitle:'), isNull);
    expect(parseSystemEmbeddedTrackId('caption:1'), isNull);
    expect(parseSystemEmbeddedTrackId('audio'), isNull);
    expect(parseSystemEmbeddedTrackId(''), isNull);
    expect(
      parseSystemEmbeddedTrackId('subtitle:2')?.kind,
      SystemEmbeddedTrackKind.subtitle,
    );
    expect(parseSystemEmbeddedTrackId('subtitle:2')?.index, 2);
  });

  test('通道 list 用解析函数，select 返回原生 bool', () async {
    final List<MethodCall> calls = <MethodCall>[];
    const MethodChannel channel = MethodChannel(
      MediaPlayerKitNativeChannels.systemTracks,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
          calls.add(call);
          switch (call.method) {
            case 'list':
              return <String, Object?>{
                'audio': <Object?>[
                  <String, Object?>{
                    'index': 0,
                    'title': 'English',
                    'language': 'en',
                    'selected': true,
                  },
                ],
                'subtitle': <Object?>[
                  <String, Object?>{
                    'index': 2,
                    'title': null,
                    'language': 'zh',
                    'selected': false,
                  },
                ],
              };
            case 'selectAudio':
              return true;
            case 'selectSubtitle':
              return false;
            default:
              return null;
          }
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final SystemEmbeddedTracksChannel port = SystemEmbeddedTracksChannel(
      channel: channel,
    );
    final PlayerEmbeddedTracks listed = await port.list(4);

    expect(listed.audio.single.id, 'audio:0');
    expect(listed.audio.single.isDefault, isTrue);
    expect(listed.subtitle.single.id, 'subtitle:2');
    expect(await port.selectAudio(4, 'audio:1'), isTrue);
    expect(await port.selectSubtitle(4, null), isFalse);
    expect(calls.map((MethodCall call) => call.method).toList(), <String>[
      'list',
      'selectAudio',
      'selectSubtitle',
    ]);
    expect(calls[1].arguments, <String, Object?>{
      'playerId': 4,
      'id': 'audio:1',
    });
    expect(calls[2].arguments, <String, Object?>{'playerId': 4, 'id': null});
  });

  test('通道载荷格式不对时返回空或 false', () async {
    const MethodChannel channel = MethodChannel(
      MediaPlayerKitNativeChannels.systemTracks,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async => 'bad');
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final SystemEmbeddedTracksChannel port = SystemEmbeddedTracksChannel(
      channel: channel,
    );
    final PlayerEmbeddedTracks listed = await port.list(1);

    expect(listed.audio, isEmpty);
    expect(listed.subtitle, isEmpty);
    expect(await port.selectAudio(1, 'audio:0'), isFalse);
    expect(await port.selectSubtitle(1, 'subtitle:0'), isFalse);
  });
}

final class _FakeSystemTracks implements SystemEmbeddedTracksPort {
  _FakeSystemTracks({
    this.listResult = PlayerEmbeddedTracks.empty,
    this.audioResult = true,
    this.subtitleResult = true,
    this.listError,
    this.audioError,
  });

  final PlayerEmbeddedTracks listResult;
  final bool audioResult;
  final bool subtitleResult;
  final Object? listError;
  final Object? audioError;

  int listCalls = 0;
  int audioCalls = 0;
  int subtitleCalls = 0;
  int? lastListPlayerId;
  int? lastAudioPlayerId;
  String? lastAudioId;
  int? lastSubtitlePlayerId;
  final List<String?> subtitleIds = <String?>[];

  @override
  Future<PlayerEmbeddedTracks> list(int playerId) async {
    listCalls++;
    lastListPlayerId = playerId;
    final Object? error = listError;
    if (error != null) throw error;
    return listResult;
  }

  @override
  Future<bool> selectAudio(int playerId, String id) async {
    audioCalls++;
    lastAudioPlayerId = playerId;
    lastAudioId = id;
    final Object? error = audioError;
    if (error != null) throw error;
    return audioResult;
  }

  @override
  Future<bool> selectSubtitle(int playerId, String? id) async {
    subtitleCalls++;
    lastSubtitlePlayerId = playerId;
    subtitleIds.add(id);
    return subtitleResult;
  }
}
