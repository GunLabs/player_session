import 'dart:developer' as developer;

/// 宿主可替换的播放日志回调。级别只有 `debug`、`warn`、`error`。
typedef PlayerLogHandler =
    void Function(
      String level,
      String message, {
      Object? error,
      StackTrace? stackTrace,
    });

/// 播放会话日志。默认写到 `dart:developer`，宿主可换掉 [handler]。
abstract final class PlayerLog {
  static PlayerLogHandler handler = _developer;

  static void debug(String message) => handler('debug', message);

  static void warn(String message, {Object? error, StackTrace? stackTrace}) =>
      handler('warn', message, error: error, stackTrace: stackTrace);

  static void error(String message, {Object? error, StackTrace? stackTrace}) =>
      handler('error', message, error: error, stackTrace: stackTrace);
}

void _developer(
  String level,
  String message, {
  Object? error,
  StackTrace? stackTrace,
}) {
  developer.log(message, name: level, error: error, stackTrace: stackTrace);
}
