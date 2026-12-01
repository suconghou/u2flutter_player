import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:video_player/video_player.dart';

import 'controller_widget.dart';
import 'video_player_control.dart';

class VideoPlayerPan extends StatefulWidget {
  const VideoPlayerPan({super.key, required this.child});
  final Widget child;

  @override
  State<VideoPlayerPan> createState() => _VideoPlayerPanState();
}

class _VideoPlayerPanState extends State<VideoPlayerPan> {
  var _movePan = 0.0;
  var _hint = '';
  var _hintOpacity = 0.0;
  var _allowSeek = false;
  var _leftSide = false;
  var _width = 1.0;
  var _height = 1.0;
  var _position = Duration.zero;
  var _brightness = 0.0;
  var _volume = 0.0;
  var _brightnessOk = false;
  var _brightnessDirty = false;
  Timer? _hintTimer;

  VideoPlayerController get controller =>
      ControllerWidget.of(context).controller;
  bool get videoInit => ControllerWidget.of(context).videoInit;

  @override
  void initState() {
    super.initState();
    unawaited(_readBrightness());
  }

  Future<void> _readBrightness() async {
    try {
      final value = await ScreenBrightness.instance.application;
      if (!mounted) return;
      _brightness = value;
      _brightnessOk = true;
    } catch (_) {}
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    if (_brightnessDirty) unawaited(_resetBrightness());
    super.dispose();
  }

  Future<void> _resetBrightness() async {
    try {
      await ScreenBrightness.instance.resetApplicationScreenBrightness();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        return GestureDetector(
          onVerticalDragStart: (d) => _onVerticalStart(d, w, h),
          onVerticalDragUpdate: (d) => _onVerticalUpdate(d),
          onVerticalDragEnd: (_) => _onVerticalEnd(),
          onHorizontalDragStart: (_) => _onHorizontalStart(w),
          onHorizontalDragUpdate: (d) => _onHorizontalUpdate(d),
          onHorizontalDragEnd: (_) => _onHorizontalEnd(),
          child: Stack(
            fit: StackFit.expand,
            children: [
              widget.child,
              Center(
                child: AnimatedOpacity(
                  opacity: _hintOpacity,
                  duration: const Duration(milliseconds: 200),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 5,
                        horizontal: 6,
                      ),
                      child: Text(
                        _hint,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              VideoPlayerControl(key: ControllerWidget.of(context).controlKey),
            ],
          ),
        );
      },
    );
  }

  void _onVerticalStart(DragStartDetails details, double width, double height) {
    _reset();
    _width = width;
    _height = height;
    _leftSide = details.localPosition.dx < width / 2;
    if (_leftSide) {
      if (!_brightnessOk) unawaited(_readBrightness());
    } else {
      _volume = controller.value.volume;
    }
  }

  void _onVerticalUpdate(DragUpdateDetails details) {
    if (!videoInit || _height <= 0) return;
    _movePan += -details.delta.dy;
    if (_leftSide) {
      if (!_brightnessOk) return;
      final v = _clamp01(_movePan / _height + _brightness);
      unawaited(_applyBrightness(v));
      setState(() {
        _hint = '亮度：${(v * 100).toInt()}%';
        _hintOpacity = 1;
      });
    } else {
      final v = _clamp01(_movePan / _height + _volume);
      unawaited(controller.setVolume(v));
      setState(() {
        _hint = '音量：${(v * 100).toInt()}%';
        _hintOpacity = 1;
      });
    }
  }

  Future<void> _applyBrightness(double value) async {
    try {
      await ScreenBrightness.instance.setApplicationScreenBrightness(value);
      _brightnessDirty = true;
    } catch (_) {}
  }

  void _onVerticalEnd() {
    if (!videoInit) return;
    if (_leftSide) {
      _brightness = _clamp01(_movePan / _height + _brightness);
    } else {
      _volume = _clamp01(_movePan / _height + _volume);
    }
    _fadeHint();
  }

  void _onHorizontalStart(double width) {
    _reset();
    _width = width;
    if (!videoInit) return;
    _position = controller.value.position;
    _allowSeek = true;
  }

  void _onHorizontalUpdate(DragUpdateDetails details) {
    if (!videoInit || !_allowSeek || _width <= 0) return;
    _movePan += details.delta.dx;
    final t = _seekTarget();
    setState(() {
      _hint =
          '${_movePan >= 0 ? '快进至' : '快退至'}：${durationStr(t.inMilliseconds)}';
      _hintOpacity = 1;
    });
  }

  Future<void> _onHorizontalEnd() async {
    if (!videoInit || !_allowSeek) return;
    await controller.seekTo(_seekTarget());
    _allowSeek = false;
    _fadeHint();
  }

  Duration _seekTarget() {
    final total = controller.value.duration.inMilliseconds;
    if (total <= 0) return Duration.zero;
    final next = (_position.inMilliseconds + (_movePan / _width) * total)
        .clamp(0, total.toDouble())
        .toInt();
    return Duration(milliseconds: next);
  }

  void _reset() {
    _movePan = 0;
    _hint = '';
    _allowSeek = false;
    _hintOpacity = 0;
  }

  void _fadeHint() {
    _hintTimer?.cancel();
    _hintTimer = Timer(const Duration(milliseconds: 800), () {
      if (mounted) setState(() => _hintOpacity = 0);
    });
  }

  double _clamp01(double v) => v.clamp(0.0, 1.0);
}
