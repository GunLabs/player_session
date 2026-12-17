/// media_player_kit 与宿主原生桥接的 channel / method 合约。
abstract final class MediaPlayerKitNativeChannels {
  static const String airPlay = 'media_player_kit/airplay';
  static const String airPlayEvents = 'media_player_kit/airplay_events';
  static const String systemCast = 'media_player_kit/system_cast';
  static const String systemTracks = 'media_player_kit/system_tracks';
}

abstract final class MediaPlayerKitNativeMethods {
  static const String airPlayGetCurrentRouteName = 'getCurrentRouteName';
  static const String systemCastOpen = 'open';
  static const String systemCastGetPositionMs = 'getPositionMs';
  static const String systemCastSetRate = 'setRate';
  static const String systemCastSetVolume = 'setVolume';
  static const String systemCastTeardown = 'teardown';
  static const String systemCastShowRoutePicker = 'showRoutePicker';
  static const String systemCastHasActivePlayer = 'hasActivePlayer';
}
