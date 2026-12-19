# player_session

Playback session that picks AVPlayer or libmpv per file and can serve a local file to AirPlay. The host builds the controls.

## Commands

```bash
flutter pub get
flutter analyze --no-pub
flutter test
```

## Boundary

- `controlsBuilder` is required. Do not ship a GunLabs player skin from this package.
- On iOS, `mp4`, `mov`, `m4v`, and `m3u8` use AVPlayer. Other suffixes use libmpv.
- `v0.1.0` is 0.x. Pin the git tag you depend on.
- Dart code in this package is MIT. media_kit and libmpv keep their own licenses.
