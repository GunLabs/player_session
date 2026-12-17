import 'media_player_backend_port.dart';

/// [MediaPlayerBackendOpenPort] 的函数式 adapter。
///
/// Kit State 用 tear-off 注入 initialize 实现，自身不再 `implements` port，
/// 便于把 open IO 边界钉在 adapter 上做单测 / 替换。
final class MediaPlayerBackendOpenAdapter implements MediaPlayerBackendOpenPort {
  const MediaPlayerBackendOpenAdapter({
    required this.onDisposeControllers,
    required this.onInitializeSystem,
    required this.onInitializeSystemPlatformView,
    required this.onInitializeMediaKit,
    required this.onPrepareAvPlayerUrl,
  });

  final Future<void> Function() onDisposeControllers;
  final Future<void> Function(String path) onInitializeSystem;
  final Future<void> Function() onInitializeSystemPlatformView;
  final Future<void> Function(String path) onInitializeMediaKit;
  final Future<void> Function({
    required String sourcePath,
    required bool isNetwork,
  })
  onPrepareAvPlayerUrl;

  @override
  Future<void> disposeControllers() => onDisposeControllers();

  @override
  Future<void> initializeSystem(String path) => onInitializeSystem(path);

  @override
  Future<void> initializeSystemPlatformView() =>
      onInitializeSystemPlatformView();

  @override
  Future<void> initializeMediaKit(String path) => onInitializeMediaKit(path);

  @override
  Future<void> prepareAvPlayerUrl({
    required String sourcePath,
    required bool isNetwork,
  }) {
    return onPrepareAvPlayerUrl(sourcePath: sourcePath, isNetwork: isNetwork);
  }
}
