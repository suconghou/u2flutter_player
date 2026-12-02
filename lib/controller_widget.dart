import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import 'video_player_control.dart';

class ControllerWidget extends InheritedWidget {
  const ControllerWidget({
    super.key,
    required this.controlKey,
    required super.child,
    required this.controller,
    required this.videoInit,
    required this.title,
  });

  final String title;
  final GlobalKey<VideoPlayerControlState> controlKey;
  final VideoPlayerController controller;
  final bool videoInit;

  static ControllerWidget of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ControllerWidget>()!;
  }

  @override
  bool updateShouldNotify(ControllerWidget oldWidget) {
    return videoInit != oldWidget.videoInit ||
        controller != oldWidget.controller ||
        title != oldWidget.title;
  }
}

String durationStr(int ms, {bool hours = false}) {
  final sec = (ms ~/ 1000).clamp(0, 24 * 3600);
  final h = sec ~/ 3600;
  final m = (sec % 3600) ~/ 60;
  final s = sec % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  if (h > 0 || hours) return '$h:${two(m)}:${two(s)}';
  return '${two(m)}:${two(s)}';
}
