import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import 'controller_widget.dart';

class VideoPlayerSlider extends StatefulWidget {
  const VideoPlayerSlider({
    super.key,
    required this.startPlayControlTimer,
    required this.cancelHideTimer,
    this.onSeekPreview,
    this.onDragChanged,
  });

  final VoidCallback startPlayControlTimer;
  final VoidCallback cancelHideTimer;
  final ValueChanged<Duration>? onSeekPreview;
  final ValueChanged<bool>? onDragChanged;
  @override
  State<VideoPlayerSlider> createState() => _VideoPlayerSliderState();
}

class _VideoPlayerSliderState extends State<VideoPlayerSlider> {
  VideoPlayerController? _listening;
  var _progress = 0.0;
  var _label = '00:00';
  var _dragging = false;

  VideoPlayerController get controller =>
      ControllerWidget.of(context).controller;
  bool get _showHours => controller.value.duration.inSeconds >= 3600;
  bool get videoInit => ControllerWidget.of(context).videoInit;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final c = controller;
    if (!identical(_listening, c)) {
      _listening?.removeListener(_sync);
      _listening = c;
      c.addListener(_sync);
      _sync();
    }
  }

  @override
  void dispose() {
    _listening?.removeListener(_sync);
    super.dispose();
  }

  void _sync() {
    if (!mounted || _dragging || !videoInit) return;
    final duration = controller.value.duration.inMilliseconds;
    if (duration <= 0) return;
    final position = controller.value.position.inMilliseconds.clamp(
      0,
      duration,
    );
    final next = position / duration * 100;
    final label = durationStr(position, hours: _showHours);
    if ((next - _progress).abs() < 0.05 && label == _label) return;
    setState(() {
      _progress = next;
      _label = label;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        inactiveTrackColor: Colors.white54,
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
        thumbShape: const RoundSliderThumbShape(
          disabledThumbRadius: 7,
          enabledThumbRadius: 7,
        ),
        showValueIndicator: ShowValueIndicator.onlyForContinuous,
      ),
      child: Slider(
        value: _progress.clamp(0, 100),
        label: _label,
        onChangeStart: (_) {
          if (!videoInit) return;
          widget.cancelHideTimer();
          _dragging = true;
          widget.onDragChanged?.call(true);
        },
        onChanged: (value) {
          if (!videoInit) return;
          widget.cancelHideTimer();
          final duration = controller.value.duration.inMilliseconds;
          final target = Duration(
            milliseconds: (value / 100 * duration).toInt(),
          );
          setState(() {
            _progress = value;
            _label = durationStr(target.inMilliseconds, hours: _showHours);
          });
          widget.onSeekPreview?.call(target);
        },
        onChangeEnd: (value) async {
          if (!videoInit) {
            _dragging = false;
            widget.onDragChanged?.call(false);
            return;
          }
          widget.startPlayControlTimer();
          final duration = controller.value.duration.inMilliseconds;
          final target = Duration(
            milliseconds: (value / 100 * duration).toInt(),
          );
          setState(() {
            _progress = value;
            _label = durationStr(target.inMilliseconds, hours: _showHours);
          });
          try {
            await controller.seekTo(target);
          } finally {
            _dragging = false;
            widget.onDragChanged?.call(false);
            if (mounted) setState(() {});
          }
        },
        min: 0,
        max: 100,
      ),
    );
  }
}
