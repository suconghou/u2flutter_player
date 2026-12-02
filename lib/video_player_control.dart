import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import 'controller_widget.dart';
import 'video_player_slider.dart';

class VideoPlayerControl extends StatefulWidget {
  const VideoPlayerControl({required super.key});

  @override
  State<VideoPlayerControl> createState() => VideoPlayerControlState();
}

class VideoPlayerControlState extends State<VideoPlayerControl> {
  VideoPlayerController get controller =>
      ControllerWidget.of(context).controller;
  bool get videoInit => ControllerWidget.of(context).videoInit;
  String get title => ControllerWidget.of(context).title;

  var _position = Duration.zero;
  var _totalDuration = Duration.zero;
  Timer? _hideTimer;
  Timer? _fadeTimer;
  var _hidePlayControl = true;
  var _playControlOpacity = 0.0;
  var _exiting = false;
  var _sliderDragging = false;

  static const _timeStyle = TextStyle(
    color: Colors.white,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  bool get _showHours => _totalDuration.inSeconds >= 3600;

  bool get _isFullScreen =>
      MediaQuery.orientationOf(context) == Orientation.landscape;

  @override
  void dispose() {
    _hideTimer?.cancel();
    _fadeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isFullScreen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isFullScreen) _toggleFullScreen();
      },
      child: GestureDetector(
        onDoubleTap: _playOrPause,
        onTap: _togglePlayControl,
        child: ColoredBox(
          color: Colors.transparent,
          child: AnimatedOpacity(
            opacity: _hidePlayControl ? 0 : _playControlOpacity,
            duration: const Duration(milliseconds: 300),
            child: IgnorePointer(
              ignoring: _hidePlayControl,
              child: Column(children: [_top(), const Spacer(), _bottom()]),
            ),
          ),
        ),
      ),
    );
  }

  void setPosition({Duration? position, Duration? totalDuration}) {
    if (!mounted) return;
    setState(() {
      if (totalDuration != null) _totalDuration = totalDuration;
      if (position != null && !_sliderDragging) _position = position;
    });
  }

  void setPreview(Duration position) {
    if (!mounted) return;
    setState(() => _position = position);
  }

  Widget _bottom() {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.black.withValues(alpha: 0.7),
            Colors.black.withValues(alpha: 0.1),
          ],
        ),
      ),
      child: SizedBox(
        height: 40,
        width: double.infinity,
        child: Row(
          children: [
            IconButton(
              padding: EdgeInsets.zero,
              iconSize: 26,
              icon: Icon(
                controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
                color: Colors.white,
              ),
              onPressed: _playOrPause,
            ),
            Expanded(
              child: VideoPlayerSlider(
                startPlayControlTimer: _startPlayControlTimer,
                cancelHideTimer: () => _hideTimer?.cancel(),
                onDragChanged: (dragging) => _sliderDragging = dragging,
                onSeekPreview: setPreview,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Text(
                '${durationStr(_position.inMilliseconds, hours: _showHours)}'
                '/${durationStr(_totalDuration.inMilliseconds, hours: _showHours)}',
                style: _timeStyle,
              ),
            ),
            IconButton(
              padding: EdgeInsets.zero,
              iconSize: 26,
              icon: Icon(
                _isFullScreen ? Icons.fullscreen_exit : Icons.fullscreen,
                color: Colors.white,
              ),
              onPressed: _toggleFullScreen,
            ),
          ],
        ),
      ),
    );
  }

  Widget _top() {
    if (!_isFullScreen) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.7),
            Colors.black.withValues(alpha: 0.1),
          ],
        ),
      ),
      child: SizedBox(
        height: 40,
        width: double.infinity,
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: _toggleFullScreen,
            ),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }

  void _playOrPause() {
    if (!videoInit) return;
    final value = controller.value;
    if (value.isPlaying) {
      unawaited(controller.pause());
    } else {
      final atEnd =
          value.duration > Duration.zero && value.position >= value.duration;
      if (atEnd) {
        unawaited(controller.seekTo(Duration.zero));
        setPosition(position: Duration.zero);
      }
      unawaited(controller.play());
    }
    setState(() {});
    _startPlayControlTimer();
  }

  void _togglePlayControl() {
    if (_hidePlayControl || _playControlOpacity == 0) {
      _fadeTimer?.cancel();
      setState(() {
        _hidePlayControl = false;
        _playControlOpacity = 1;
      });
      _startPlayControlTimer();
      return;
    }
    _hideTimer?.cancel();
    _beginFadeOut();
  }

  void _startPlayControlTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) _beginFadeOut();
    });
  }

  void _beginFadeOut() {
    setState(() => _playControlOpacity = 0);
    _fadeTimer?.cancel();
    _fadeTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _hidePlayControl = true);
    });
  }

  Future<void> _toggleFullScreen() async {
    if (_exiting) return;
    _exiting = true;
    try {
      if (_isFullScreen) {
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
        ]);
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
        await Future<void>.delayed(const Duration(milliseconds: 400));
        if (mounted) {
          await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
        }
      } else {
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      }
    } finally {
      _exiting = false;
    }
    if (mounted) _startPlayControlTimer();
  }
}
