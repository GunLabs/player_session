import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/player_session.dart';
import 'package:player_session/src/media_player_value_store.dart';

void main() {
  testWidgets('PlayerSessionShell shows loader when not initialized', (
    tester,
  ) async {
    final store = MediaPlayerValueStore();
    await tester.pumpWidget(
      MaterialApp(
        home: PlayerSessionShell(
          valueListenable: store.notifier,
          videoWidget: const SizedBox(),
          controlsContextFor: (value) => PlayerControlsContext(
            value: value,
            isVisible: true,
            togglePlayPause: () {},
            seekToFraction: (_) {},
            seekTo: (_) async {},
            setPlaybackSpeed: (_) async {},
            keepControlsVisible: () {},
            temporarilyShowControls: () {},
            hideControls: () {},
            airPlayAvailable: false,
            airPlayDeviceName: null,
            stopPlayback: () async {},
          ),
          controlsBuilder: (_, __) => const SizedBox(),
          onToggleControlsVisibility: () {},
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    store.dispose();
  });

  testWidgets('PlayerSessionShell uses the host frame before initialized', (
    tester,
  ) async {
    final store = MediaPlayerValueStore();
    await tester.pumpWidget(
      MaterialApp(
        home: PlayerSessionShell(
          valueListenable: store.notifier,
          videoWidget: const SizedBox(),
          beforeFirstFrame: const Text('cover'),
          controlsContextFor: (value) => PlayerControlsContext(
            value: value,
            isVisible: true,
            togglePlayPause: () {},
            seekToFraction: (_) {},
            seekTo: (_) async {},
            setPlaybackSpeed: (_) async {},
            keepControlsVisible: () {},
            temporarilyShowControls: () {},
            hideControls: () {},
            airPlayAvailable: false,
            airPlayDeviceName: null,
            stopPlayback: () async {},
          ),
          controlsBuilder: (_, __) => const SizedBox(),
          onToggleControlsVisibility: () {},
        ),
      ),
    );
    expect(find.text('cover'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    store.dispose();
  });

  testWidgets('PlayerSessionShell builds video when initialized', (
    tester,
  ) async {
    final store = MediaPlayerValueStore();
    store.value = store.value.copyWith(initialized: true);
    await tester.pumpWidget(
      MaterialApp(
        home: PlayerSessionShell(
          valueListenable: store.notifier,
          videoWidget: const Text('video'),
          controlsContextFor: (value) => PlayerControlsContext(
            value: value,
            isVisible: true,
            togglePlayPause: () {},
            seekToFraction: (_) {},
            seekTo: (_) async {},
            setPlaybackSpeed: (_) async {},
            keepControlsVisible: () {},
            temporarilyShowControls: () {},
            hideControls: () {},
            airPlayAvailable: false,
            airPlayDeviceName: null,
            stopPlayback: () async {},
          ),
          controlsBuilder: (_, __) => const Text('controls'),
          onToggleControlsVisibility: () {},
        ),
      ),
    );
    expect(find.text('video'), findsOneWidget);
    expect(find.text('controls'), findsOneWidget);
    store.dispose();
  });
}
