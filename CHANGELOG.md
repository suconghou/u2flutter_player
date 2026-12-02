## 0.1.2

- Keep the time label width constant so the progress bar stops resizing while dragging
- Format position and total with the same hour width
- Stop playback ticks from overwriting the previewed position during a drag

## 0.1.1

- Fix horizontal seek using a stale width, jumping to the start or end on the first swipe
- Apply volume and brightness live while dragging instead of on release
- Retry brightness read so a transient failure no longer disables the gesture
- Keep controls visible when tapped during fade-out
- Hold slider position until seek completes and preview time while dragging
- Pause at the end instead of resetting to zero, replay from start
- Add a retry button to the error surface
- Release `_exiting` in `finally`, restore orientation only after fullscreen
- Reset state when the url changes

## 0.1.0

- Dart 3.14 / Flutter 3.50, `material_ui`, `video_player` 2.14
- `VideoPlayerController.networkUrl`, `PopScope`, orientation fullscreen
- Per-URL controller reuse across rotate remounts without a 2s leak
- Volume / brightness gestures, wakelock while playing
- Fix slider time label, brightness assignment bug, rewind hint, leaks

## 0.0.4

- Improve render
