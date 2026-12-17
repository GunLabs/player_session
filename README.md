# player_session

A playback session that picks AVPlayer or libmpv per file, can serve a local file to AirPlay, and requires the host to build the controls.

## Usage

`controlsBuilder` is required.

```dart
import 'package:flutter/widgets.dart';
import 'package:player_session/player_session.dart';

PlayerSession(
  sourcePath: path,
  controlsBuilder: (context, controls) {
    return const SizedBox.shrink();
  },
)
```

`sourcePath` is a local path or a network URL. `onValueChanged` runs on every internal state change. `controller` is for callers outside the widget tree.

## Backends

On iOS, `mp4`, `mov`, `m4v`, and `m3u8` use AVPlayer. Other suffixes, including `mkv`, use libmpv. On every other platform, libmpv plays the file.

## AirPlay

A local file is served from a temporary HTTP server so AirPlay can read it. The host app must allow that cleartext request. On iOS, add `NSAllowsArbitraryLoads` under `NSAppTransportSecurity` in the app `Info.plist`.

## License

The Dart code in this package is MIT.

media_kit and libmpv ship under their own licenses. Those terms are separate from this MIT grant.

## Versions

`v0.1.0` is a 0.x release. A later 0.x tag can break the API. Pin the tag you depend on.
