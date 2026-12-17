import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart' hide PlayerLog;
import 'package:media_kit_video/media_kit_video.dart';
import 'package:video_player/video_player.dart';

import 'backend/media_backend_selector.dart';
import 'media_player_airplay_local.dart';
import 'media_player_airplay_route.dart';
import 'media_player_backend_adapter.dart';
import 'media_player_backend_controllers.dart';
import 'media_player_backend_port.dart';
import 'media_player_controls.dart';
import 'media_player_controls_visibility.dart';
import 'media_player_embedded_tracks.dart';
import 'media_player_kit_controller.dart';
import 'media_player_kit_controller_binding.dart';
import 'media_player_open_failure.dart';
import 'media_player_kit_shell.dart';
import 'media_player_media_kit_listeners.dart';
import 'media_player_media_kit_opener.dart';
import 'media_player_lifecycle_policy.dart';
import 'media_player_completion_policy.dart';
import 'media_player_controls_context_factory.dart';
import 'media_player_controls_visibility_policy.dart';
import 'media_player_init_policy.dart';
import 'media_player_open_after_plan.dart';
import 'media_player_open_side_effects.dart';
import 'media_player_open_state.dart';
import 'media_player_open_uri.dart';
import 'media_player_playback_ops.dart';
import 'player_log.dart';
import 'media_player_session.dart';
import 'media_player_surface_policy.dart';
import 'media_player_system_opener.dart';
import 'media_player_system_video.dart';
import 'media_player_value.dart';
import 'media_player_value_forward_policy.dart';
import 'media_player_value_store.dart';
import 'media_player_widget_policy.dart';
import 'media_player_widget_update_plan.dart';
import 'system_embedded_tracks.dart';

/// 不是本机 mpv 时不读 `chapter-list`。
Future<String?> readMpvChapterList(PlatformPlayer? platform) async {
  if (platform is! NativePlayer) return null;
  try {
    return await platform.getProperty('chapter-list');
  } catch (_) {
    return null;
  }
}

/// 基于 `media_kit` 封装的 Flutter 视频播放器组件。
class PlayerSession extends StatefulWidget {
  const PlayerSession({
    super.key,
    required this.sourcePath,
    this.autoPlay = true,
    this.loop = false,
    this.fit = BoxFit.contain,
    this.onPlaybackCompleted,
    required this.controlsBuilder,
    this.pauseOnBackground = true,
    this.preferPlatformViewOnIOS = false,
    this.onValueChanged,
    this.controller,
    this.beforeFirstFrame,
  });

  /// 本地或网络文件路径。
  final String sourcePath;

  /// 是否自动播放。
  final bool autoPlay;

  /// 是否开启循环播放。
  final bool loop;

  /// 视频内容的缩放模式。
  final BoxFit fit;

  /// 播放完成回调（仅当非循环播放时触发）。
  final VoidCallback? onPlaybackCompleted;

  /// 自定义控制层构建器。
  ///
  /// kit 不再提供默认控件视觉；宿主必须注入自身控件（可为 `SizedBox.shrink()`
  /// 以完全隐藏控件叠层）。
  final PlayerControlsBuilder controlsBuilder;

  /// 第一帧出来之前由宿主画上的画面。缺省是居中的进度圈。
  final Widget? beforeFirstFrame;

  /// Whether to automatically pause playback when the app goes to the background.
  final bool pauseOnBackground;

  /// Whether to prefer the native platform-view video surface on iOS.
  final bool preferPlatformViewOnIOS;

  /// Optional listener fired whenever the internal [PlayerValue] changes
  /// (position / duration / playing / buffering / completed transitions).
  ///
  /// Called on every internal state change. Host should debounce as needed —
  /// this fires on every internal stream tick (~100ms).
  final ValueChanged<PlayerValue>? onValueChanged;

  /// Optional external controller. Callers outside the widget tree use
  /// [PlayerSessionController] to drive playback.
  final PlayerSessionController? controller;

  @override
  State<PlayerSession> createState() => _PlayerSessionState();
}

class _PlayerSessionState extends State<PlayerSession>
    with WidgetsBindingObserver
    implements PlayerSessionControllerBinding {
  /// Toggle to enable the native FlutterAVPlayerView backend on iOS (shows system controls).
  /// Disabled by default to keep our custom overlay (lock/speed) consistent on tap.
  static const bool _enableAvPlayerView = false;

  MediaPlayerBackend? _backend;

  /// System / media_kit 控制器所有权（见 [MediaPlayerBackendControllers]）。
  final MediaPlayerBackendControllers _backends =
      MediaPlayerBackendControllers();
  final SystemEmbeddedTracksPort _systemEmbeddedTracks =
      const SystemEmbeddedTracksChannel();
  Player? get _player => _backends.mediaKit;
  VideoController? get _videoController => _backends.mediaKitVideo;
  VideoPlayerController? get _videoPlayerController => _backends.system;

  int? get _systemPlayerId {
    final VideoPlayerController? controller = _videoPlayerController;
    if (controller == null) return null;
    // video_player 仅对测试暴露 playerId，系统轨通道仍要用它。
    // ignore: invalid_use_of_visible_for_testing_member
    return controller.playerId;
  }

  List<StreamSubscription<dynamic>> get _subscriptions =>
      _backends.subscriptions;
  final MediaPlayerValueStore _valueStore = MediaPlayerValueStore();
  ValueNotifier<PlayerValue> get _value => _valueStore.notifier;
  late final MediaPlayerAirPlayLocalSupport _airPlayLocal =
      MediaPlayerAirPlayLocalSupport(onLog: _log);
  final PlayerAirPlayRouteBinding _airPlayRoute =
      PlayerAirPlayRouteBinding();
  final MediaPlayerControlsVisibility _controlsVisibility =
      MediaPlayerControlsVisibility();
  bool get _controlsVisible => _controlsVisibility.visible;
  bool _isDisposed = false;
  bool _completionCallbackFired = false;
  bool _airPlayAvailable = false;
  bool _useAvPlayerView = false;
  bool _usePlatformViewForSystemPlayer = false;
  String? get _airPlayDeviceName => _airPlayRoute.deviceName;
  double _playbackSpeed = 1.0;
  final MediaPlayerSession _session = MediaPlayerSession();
  int _sourceGeneration = 0;
  Future<void> _sourceLoad = Future<void>.value();

  bool _isCurrentSource(int generation) =>
      !_isDisposed && mounted && generation == _sourceGeneration;

  void _writeSourceValue(int generation, PlayerValue value) {
    if (_isCurrentSource(generation)) _value.value = value;
  }

  void _sourceEffect(int generation, VoidCallback effect) {
    if (_isCurrentSource(generation)) effect();
  }

  MediaPlayerBackendOpenPort _backendOpenFor(int generation) =>
      MediaPlayerBackendOpenAdapter(
        onDisposeControllers: _disposeControllers,
        onInitializeSystem: (path) => _initializeSystemPlayer(path, generation),
        onInitializeSystemPlatformView: () async {
          if (!_isCurrentSource(generation)) return;
          _initializePlatformViewValue();
          if (MediaPlayerInitPolicy.shouldSetStateAfterPlatformViewOpen(
            mounted: mounted,
          )) {
            setState(() {});
          }
        },
        onInitializeMediaKit: (path) =>
            _initializeMediaKitPlayer(path, generation),
        onPrepareAvPlayerUrl:
            ({required String sourcePath, required bool isNetwork}) async {
              if (!_isCurrentSource(generation)) return;
              await _airPlayLocal.prepareAvPlayerUrl(
                sourcePath: sourcePath,
                isNetwork: isNetwork,
              );
            },
      );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // onValueChanged runs on every internal state change.
    _value.addListener(_forwardValueChange);
    _value.addListener(_syncSessionFromValue);
    // controller is for callers outside the widget tree.
    widget.controller?.attach(this);
    _session.openSource(widget.sourcePath);
    if (MediaPlayerInitPolicy.shouldAttachAirPlayRoute(isIOS: Platform.isIOS)) {
      _airPlayRoute.attach(
        isMounted: () => mounted,
        onDeviceChanged: (_) {
          if (MediaPlayerInitPolicy.shouldSetStateOnAirPlayDeviceChange(
            mounted: mounted,
          )) {
            setState(() {});
          }
        },
        log: _log,
      );
    }
    unawaited(_loadSource());
  }

  void _log(String message) {
    PlayerLog.debug('[airplay] $message');
  }

  Future<void> _loadSource() async {
    final generation = ++_sourceGeneration;
    final path = widget.sourcePath;
    // 换源同帧就撤销旧值；backend 停止期间不能把 A 的控件附到 B。
    _valueStore.reset();
    _session.openSource(path);
    _sourceLoad = _sourceLoad
        .then((_) => _loadSourceRequest(path, generation))
        .catchError((Object error, StackTrace stackTrace) {
          PlayerLog.error(
            'Source load failed',
            error: error,
            stackTrace: stackTrace,
          );
          if (_isCurrentSource(generation) &&
              PlayerOpenUri.isNetwork(path)) {
            _writeSourceValue(
              generation,
              MediaPlayerOpenFailure.mark(_value.value),
            );
          }
        });
    await _sourceLoad;
  }

  Future<void> _loadSourceRequest(String path, int generation) async {
    if (!_isCurrentSource(generation)) return;
    await _stopPlayback();
    await _disposeControllers();
    if (!_isCurrentSource(generation)) return;
    _controlsVisibility.cancelHideTimer();
    _controlsVisibility.visible =
        MediaPlayerWidgetPolicy.shouldShowControlsOnOpen();
    _valueStore.reset();
    if (MediaPlayerWidgetPolicy.shouldClearCompletionFiredOnOpen()) {
      _completionCallbackFired = false;
    }
    _airPlayLocal.clearUrlFuture();

    final MediaPlayerOpenPlan plan = _session.planOpen(
      sourcePath: path,
      isIOS: Platform.isIOS,
      preferPlatformViewOnIOS: widget.preferPlatformViewOnIOS,
      enableAvPlayerView: _enableAvPlayerView,
    );
    _log(
      'Selecting backend=${plan.backend} '
      'path=${PlayerOpenUri.logLabel(plan.sourcePath)}',
    );
    MediaPlayerOpenState.applyPlanFlags(
      plan,
      setBackend: (b) => _backend = b,
      setUsePlatformView: (v) => _usePlatformViewForSystemPlayer = v,
      setUseAvPlayerView: (v) => _useAvPlayerView = v,
    );

    await MediaPlayerOpenRunner(_backendOpenFor(generation)).run(
      plan,
      onSystemFailure: (Object error, StackTrace stackTrace) async {
        if (!_isCurrentSource(generation)) {
          Error.throwWithStackTrace(error, stackTrace);
        }
        PlayerLog.error(
          'System backend failed, fallback to media_kit',
          error: error,
          stackTrace: stackTrace,
        );
        final MediaPlayerOpenPlan fallback = _session.planSystemFallback(
          sourcePath: plan.sourcePath,
        );
        MediaPlayerOpenState.applyPlanFlags(
          fallback,
          setBackend: (b) => _backend = b,
          setUsePlatformView: (v) => _usePlatformViewForSystemPlayer = v,
          setUseAvPlayerView: (v) => _useAvPlayerView = v,
        );
        return fallback;
      },
    );
  }

  @override
  void didUpdateWidget(covariant PlayerSession oldWidget) {
    super.didUpdateWidget(oldWidget);
    final actions = MediaPlayerWidgetUpdatePlan.plan(
      previousPath: oldWidget.sourcePath,
      nextPath: widget.sourcePath,
      previousLoop: oldWidget.loop,
      nextLoop: widget.loop,
      previousController: oldWidget.controller,
      nextController: widget.controller,
    );
    for (final action in actions) {
      switch (action) {
        case MediaPlayerWidgetUpdateAction.reloadSource:
          unawaited(_loadSource());
        case MediaPlayerWidgetUpdateAction.updateLoopMode:
          _setLoopMode(widget.loop);
        case MediaPlayerWidgetUpdateAction.rebindController:
          // re-bind controller if the host swapped it
          oldWidget.controller?.detach(this);
          widget.controller?.attach(this);
      }
    }
  }

  // PlayerSessionControllerBinding impl
  @override
  PlayerValue currentValue() => _value.value;

  @override
  Future<void> togglePlayPause() => _togglePlayback();

  @override
  Future<void> seekToFraction(double fraction) => _seekToFraction(fraction);

  @override
  Future<void> seekTo(Duration position) => _seekTo(position);

  @override
  Future<void> setPlaybackSpeed(double speed) => _setPlaybackSpeed(speed);

  @override
  Future<void> setVolume(double volume) => _setVolume(volume);

  @override
  Future<void> pauseForHandoff() {
    // 投屏 handoff：仅 pause 活跃后端，不 dispose，便于恢复本地播放。
    return MediaPlayerPlaybackOps.pause(
      backend: _backend,
      system: _videoPlayerController,
      mediaKit: _player,
    );
  }

  @override
  Future<PlayerEmbeddedTracks> readEmbeddedTracks() {
    final player = _player;
    return readEmbeddedTracksForBackend(
      hasMediaKitPlayer: player != null,
      readMediaKit: () => _readMediaKitEmbeddedTracks(player),
      systemPlayerId: _systemPlayerId,
      system: _systemEmbeddedTracks,
    );
  }

  Future<PlayerEmbeddedTracks> _readMediaKitEmbeddedTracks(
    Player? player,
  ) async {
    if (player == null) return PlayerEmbeddedTracks.empty;
    try {
      final tracks = player.state.tracks;
      return PlayerEmbeddedTracks(
        audio: [
          for (final track in tracks.audio)
            PlayerEmbeddedTrack(
              id: track.id,
              title: track.title,
              language: track.language,
              isDefault: track.isDefault ?? false,
            ),
        ],
        subtitle: [
          for (final track in tracks.subtitle)
            PlayerEmbeddedTrack(
              id: track.id,
              title: track.title,
              language: track.language,
              isDefault: track.isDefault ?? false,
            ),
        ],
      );
    } catch (_) {
      return PlayerEmbeddedTracks.empty;
    }
  }

  @override
  Future<bool> selectAudioTrack(String id) {
    final player = _player;
    return selectEmbeddedAudioForBackend(
      hasMediaKitPlayer: player != null,
      selectMediaKit: () => _selectMediaKitAudioTrack(player, id),
      systemPlayerId: _systemPlayerId,
      system: _systemEmbeddedTracks,
      id: id,
    );
  }

  Future<bool> _selectMediaKitAudioTrack(Player? player, String id) async {
    if (player == null) return false;
    try {
      AudioTrack? match;
      for (final track in player.state.tracks.audio) {
        if (track.id == id) {
          match = track;
          break;
        }
      }
      if (match == null) return false;
      await player.setAudioTrack(match);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> selectSubtitleTrack(String? id) {
    final player = _player;
    return selectEmbeddedSubtitleForBackend(
      hasMediaKitPlayer: player != null,
      selectMediaKit: () => _selectMediaKitSubtitleTrack(player, id),
      systemPlayerId: _systemPlayerId,
      system: _systemEmbeddedTracks,
      id: id,
    );
  }

  Future<bool> _selectMediaKitSubtitleTrack(Player? player, String? id) async {
    if (player == null) return false;
    try {
      if (id == null) {
        await player.setSubtitleTrack(SubtitleTrack.no());
        return true;
      }
      SubtitleTrack? match;
      for (final track in player.state.tracks.subtitle) {
        if (track.id == id) {
          match = track;
          break;
        }
      }
      if (match == null) return false;
      await player.setSubtitleTrack(match);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> readChapterListProperty() async {
    final player = _player;
    if (player == null) return null;
    return readMpvChapterList(player.platform);
  }

  /// Forwards each internal value change to onValueChanged.
  /// Schedule via microtask so listeners don't run
  /// inside ValueNotifier dispatch (avoids reentrancy issues).
  void _forwardValueChange() {
    if (!MediaPlayerValueForwardPolicy.shouldForward(
      isDisposed: _isDisposed,
      hasCallback: widget.onValueChanged != null,
    )) {
      return;
    }
    final cb = widget.onValueChanged!;
    final snapshot = _value.value;
    final generation = _sourceGeneration;
    scheduleMicrotask(() {
      if (!MediaPlayerValueForwardPolicy.shouldDeliverInMicrotask(
        isDisposed: !_isCurrentSource(generation),
      )) {
        return;
      }
      cb(snapshot);
    });
  }

  /// backend value → session 快照（seek/speed 决策 locality）。
  void _syncSessionFromValue() {
    if (_isDisposed) return;
    _session.applyPlayerValue(_value.value);
  }

  @override
  void dispose() {
    _isDisposed = true;
    _sourceGeneration++;
    _value.removeListener(_forwardValueChange);
    _value.removeListener(_syncSessionFromValue);
    _session.clear();
    // unbind the external controller
    widget.controller?.detach(this);
    WidgetsBinding.instance.removeObserver(this);
    _airPlayRoute.detach();
    switch (MediaPlayerDisposePolicy.plan()) {
      case MediaPlayerDisposePath.fullDispose:
        unawaited(
          _sourceLoad
              .then((_) async {
                await _stopPlayback();
                await _disposeControllers();
              })
              .catchError((Object error, StackTrace stackTrace) {
                PlayerLog.error(
                  'Source cleanup failed',
                  error: error,
                  stackTrace: stackTrace,
                );
              }),
        );
    }
    _controlsVisibility.dispose();
    _valueStore.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final actions = MediaPlayerLifecyclePolicy.plan(
      state: state,
      usePlatformViewForSystemPlayer: _usePlatformViewForSystemPlayer,
      shouldPausePlayback: MediaPlayerSessionPolicy.shouldPauseOnBackground(
        pauseOnBackground: widget.pauseOnBackground,
        isPlaying: _value.value.playing,
      ),
    );
    for (final action in actions) {
      switch (action) {
        case MediaPlayerLifecycleAction.none:
          break;
        case MediaPlayerLifecycleAction.refreshPlatformViewValue:
          // iOS hybrid composition：resumed 后 copyWith 触发控件重绘。
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (MediaPlayerLifecyclePolicy.shouldApplyPlatformViewRefreshInPostFrame(
              mounted: mounted,
              isDisposed: _isDisposed,
              initialized: _value.value.initialized,
            )) {
              _value.value = _value.value.copyWith();
            }
          });
        case MediaPlayerLifecycleAction.pausePlayback:
          unawaited(
            MediaPlayerPlaybackOps.pause(
              backend: _backend,
              system: _videoPlayerController,
              mediaKit: _player,
            ),
          );
      }
    }
  }

  Future<void> _stopPlayback() {
    return MediaPlayerPlaybackOps.stop(
      backend: _backend,
      system: _videoPlayerController,
      mediaKit: _player,
    );
  }

  Future<void> _disposeControllers() async {
    await _backends.cancelSubscriptions();
    await _disposeVideoPlayer();
    await _airPlayLocal.dispose();
    await _disposeMediaKit();
  }

  Future<void> _disposeVideoPlayer() => _backends.disposeSystem();

  void _initializePlatformViewValue() {
    _airPlayAvailable =
        MediaPlayerSurfacePolicy.airPlayAvailableAfterSystemOpen(
          isIOS: Platform.isIOS,
        );
    _value.value = MediaPlayerSurfacePolicy.platformViewInitialValue(
      autoPlay: widget.autoPlay,
    );
  }

  Future<void> _disposeMediaKit() async {
    await _backends.disposeMediaKit();
  }

  Future<void> _initializeMediaKitPlayer(String path, int generation) async {
    if (!_isCurrentSource(generation)) return;
    _controlsVisibility.cancelHideTimer();
    _controlsVisibility.visible = true;
    _valueStore.reset();
    _completionCallbackFired = false;
    if (MediaPlayerOpenSideEffects.shouldClearAirPlayAvailableOnMediaKitOpen()) {
      _airPlayAvailable = false;
    }

    try {
      final MediaPlayerMediaKitOpenResult opened =
          await MediaPlayerMediaKitOpener.open(
            request: MediaPlayerMediaKitOpenRequest(
              path: path,
              autoPlay: widget.autoPlay,
              loop: widget.loop,
              playbackSpeed: _playbackSpeed,
              volume: _volume,
            ),
            attachListeners: (player) =>
                _attachMediaKitListeners(player, generation, path),
            isCurrent: () => _isCurrentSource(generation),
          );
      switch (MediaPlayerOpenAfterPlan.plan(
        shouldDisposeIfUnmounted:
            MediaPlayerOpenSideEffects.shouldDisposeOpenedPlayerIfUnmounted(
              mounted: _isCurrentSource(generation),
            ),
      )) {
        case MediaPlayerOpenAfterAction.disposeOpenedAndReturn:
          await opened.player.dispose();
          return;
        case MediaPlayerOpenAfterAction.attachAndPresent:
          _backends.attachMediaKit(opened);
          await _setLoopMode(widget.loop);
          if (!_isCurrentSource(generation)) return;
          if (MediaPlayerOpenAfterPlan.shouldShowControls(
            autoPlay: widget.autoPlay,
          )) {
            _temporarilyShowControls();
          }
          if (MediaPlayerOpenAfterPlan.shouldSetState(mounted: mounted)) {
            setState(() {});
          }
      }
    } catch (error, stackTrace) {
      PlayerLog.error(
        'Failed to open media',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> _initializeSystemPlayer(String path, int generation) async {
    if (!_isCurrentSource(generation)) return;
    final MediaPlayerSystemOpenResult opened =
        await MediaPlayerSystemOpener.open(
          request: MediaPlayerSystemOpenRequest(
            path: path,
            loop: widget.loop,
            autoPlay: widget.autoPlay,
            usePlatformView: _usePlatformViewForSystemPlayer,
            playbackSpeed: _playbackSpeed,
            volume: _volume,
          ),
          log: _log,
          readValue: () => _value.value,
          writeValue: (next) => _writeSourceValue(generation, next),
          onPlaying: () => _sourceEffect(generation, _scheduleHideControls),
          onPausedOrBufferingKeepVisible: () =>
              _sourceEffect(generation, _keepControlsVisible),
          onCompleted: () {
            if (!_isCurrentSource(generation)) return;
            if (MediaPlayerCompletionPolicy.shouldFireCompletion(
              isLoop: widget.loop,
              alreadyFired: _completionCallbackFired,
            )) {
              _completionCallbackFired = true;
              widget.onPlaybackCompleted?.call();
            }
          },
          isLoop: () => widget.loop,
          isCurrent: () => _isCurrentSource(generation),
        );

    if (!_isCurrentSource(generation)) {
      opened.controller.removeListener(opened.listener);
      await opened.controller.dispose();
      return;
    }
    _backends.attachSystem(opened);
    await _setLoopMode(widget.loop);
    if (!_isCurrentSource(generation)) return;
    _airPlayAvailable =
        MediaPlayerSurfacePolicy.airPlayAvailableAfterSystemOpen(
          isIOS: Platform.isIOS,
        );
    _log('AirPlay available flag set to $_airPlayAvailable');
    if (MediaPlayerOpenSideEffects.shouldTemporarilyShowControls(
      autoPlay: widget.autoPlay,
    )) {
      _temporarilyShowControls();
    }
    if (MediaPlayerOpenSideEffects.shouldSetStateAfterSystemOpen(
      mounted: mounted,
    )) {
      setState(() {});
    }
  }

  Future<void> _setLoopMode(bool loop) {
    return _backends.setLoopMode(backend: _backend, loop: loop);
  }

  void _attachMediaKitListeners(Player player, int generation, String path) {
    MediaPlayerMediaKitListeners.attach(
      player: player,
      subscriptions: _subscriptions,
      readValue: () => _value.value,
      writeValue: (next) => _writeSourceValue(generation, next),
      onPlaying: () => _sourceEffect(generation, _scheduleHideControls),
      onPausedOrKeepVisible: () =>
          _sourceEffect(generation, _keepControlsVisible),
      isLoop: () => widget.loop,
      hasFiredCompletion: () =>
          !_isCurrentSource(generation) || _completionCallbackFired,
      markCompletionFired: () =>
          _sourceEffect(generation, () => _completionCallbackFired = true),
      clearCompletionFired: () =>
          _sourceEffect(generation, () => _completionCallbackFired = false),
      onPlaybackCompleted: () =>
          _sourceEffect(generation, () => widget.onPlaybackCompleted?.call()),
      isNetwork: PlayerOpenUri.isNetwork(path),
      isCurrent: () => _isCurrentSource(generation),
    );
  }

  Future<void> _togglePlayback() {
    return MediaPlayerPlaybackOps.toggle(
      backend: _backend,
      system: _videoPlayerController,
      mediaKit: _player,
      mediaKitPlaying: _value.value.playing,
      log: _log,
      onPausedKeepVisible: _keepControlsVisible,
      onPlayingShowControls: _temporarilyShowControls,
    );
  }

  Future<void> _play() {
    return MediaPlayerPlaybackOps.play(
      backend: _backend,
      system: _videoPlayerController,
      mediaKit: _player,
    );
  }

  Future<void> _setPlaybackSpeed(double speed) async {
    _playbackSpeed = await MediaPlayerPlaybackOps.setPlaybackSpeed(
      session: _session,
      speed: speed,
      backend: _backend,
      system: _videoPlayerController,
      mediaKit: _player,
      log: _log,
    );
  }

  double _volume = 1.0;

  /// 音量 \[0.0, 1.0\]；media_kit 使用 0–100，video_player 使用 0–1。
  Future<void> _setVolume(double volume) async {
    _volume = await MediaPlayerPlaybackOps.setVolume(
      session: _session,
      volume: volume,
      backend: _backend,
      system: _videoPlayerController,
      mediaKit: _player,
      log: _log,
    );
  }

  Future<void> _seekToFraction(double fraction) {
    return MediaPlayerPlaybackOps.seekToFraction(
      session: _session,
      fraction: fraction,
      seekTo: _seekTo,
    );
  }

  Future<void> _seekTo(Duration position) {
    return MediaPlayerPlaybackOps.seek(
      session: _session,
      position: position,
      backend: _backend,
      system: _videoPlayerController,
      mediaKit: _player,
      isDisposed: _isDisposed,
      isMounted: () => mounted,
      isSameSystem: (c) => c == _videoPlayerController,
    );
  }

  void _scheduleHideControls() {
    _controlsVisibility.scheduleHide(
      shouldHide: () => MediaPlayerControlsVisibilityPolicy.shouldScheduleHide(
        mounted: mounted,
        isDisposed: _isDisposed,
        playing: _value.value.playing,
      ),
      hide: _hideControls,
    );
  }

  void _keepControlsVisible() {
    _controlsVisibility.keepVisible(
      canUpdate: () => MediaPlayerControlsVisibilityPolicy.canUpdate(
        mounted: mounted,
        isDisposed: _isDisposed,
      ),
      onShow: () => setState(() {}),
    );
  }

  void _temporarilyShowControls() {
    _controlsVisibility.temporarilyShow(
      canUpdate: () => MediaPlayerControlsVisibilityPolicy.canUpdate(
        mounted: mounted,
        isDisposed: _isDisposed,
      ),
      isPlaying: _value.value.playing,
      onShow: () => setState(() {}),
      scheduleAutoHide: _scheduleHideControls,
    );
  }

  void _hideControls() {
    _controlsVisibility.hide(
      canUpdate: () => MediaPlayerControlsVisibilityPolicy.canUpdate(
        mounted: mounted,
        isDisposed: _isDisposed,
      ),
      onHide: () => setState(() {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (MediaPlayerSurfacePolicy.shouldUseAvPlayerView(
      useAvPlayerView: _useAvPlayerView,
      isIOS: Platform.isIOS,
    )) {
      final bool isNetwork = MediaPlayerSurfacePolicy.isNetworkSource(
        widget.sourcePath,
      );
      final Future<String?> avUrlFuture = _airPlayLocal.ensureAvPlayerUrl(
        sourcePath: widget.sourcePath,
        isNetwork: isNetwork,
      );

      return FutureBuilder<String?>(
        future: avUrlFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _beforeFirstFrame();
          }
          final String servedUrl = snapshot.data ?? widget.sourcePath;
          _log(
            'Using FlutterAVPlayerView isNetwork=$isNetwork '
            'servedUrl=${PlayerOpenUri.logLabel(servedUrl)} '
            'src=${PlayerOpenUri.logLabel(widget.sourcePath)}',
          );
          final Widget videoWidget = MediaPlayerSystemVideo.avPlayerView(
            keySource: servedUrl,
            isNetwork: isNetwork,
            servedUrl: servedUrl,
            sourcePath: widget.sourcePath,
            loop: widget.loop,
          );
          return _buildPlayerShell(videoWidget);
        },
      );
    }

    final bool isSystemBackend = _backend == MediaPlayerBackend.system;
    final Player? player = _player;
    final VideoController? videoController = _videoController;
    final VideoPlayerController? videoPlayerController = _videoPlayerController;

    final bool ready = MediaPlayerSurfacePolicy.isSurfaceReady(
      backend: _backend,
      hasSystemController: videoPlayerController != null,
      hasMediaKitPlayer: player != null,
      hasMediaKitVideo: videoController != null,
    );

    if (!ready) {
      return _beforeFirstFrame();
    }

    final Widget videoWidget = isSystemBackend && videoPlayerController != null
        ? MediaPlayerSystemVideo.build(
            controller: videoPlayerController,
            fit: widget.fit,
            usePlatformViewOnIos: _usePlatformViewForSystemPlayer,
          )
        : Video(controller: videoController!, fit: widget.fit, controls: null);

    return _buildPlayerShell(videoWidget);
  }

  Widget _beforeFirstFrame() {
    return widget.beforeFirstFrame ??
        const Center(child: CircularProgressIndicator());
  }

  Widget _buildPlayerShell(Widget videoWidget) {
    return PlayerSessionShell(
      valueListenable: _value,
      videoWidget: videoWidget,
      beforeFirstFrame: widget.beforeFirstFrame,
      controlsContextFor: (value) => MediaPlayerControlsContextFactory.build(
        value: value,
        isVisible: _controlsVisible,
        togglePlayPause: () => unawaited(_togglePlayback()),
        play: () => unawaited(_play()),
        seekToFraction: (fraction) => unawaited(_seekToFraction(fraction)),
        seekTo: (position) => _seekTo(position),
        setPlaybackSpeed: (speed) => _setPlaybackSpeed(speed),
        keepControlsVisible: _keepControlsVisible,
        temporarilyShowControls: _temporarilyShowControls,
        hideControls: _hideControls,
        airPlayAvailable: _airPlayAvailable,
        airPlayDeviceName: _airPlayDeviceName,
        stopPlayback: _stopPlayback,
      ),
      controlsBuilder: widget.controlsBuilder,
      onToggleControlsVisibility: () {
        if (MediaPlayerControlsVisibilityPolicy.shouldHideOnToggle(
          currentlyVisible: _controlsVisible,
        )) {
          _hideControls();
        } else {
          _temporarilyShowControls();
        }
      },
    );
  }
}
