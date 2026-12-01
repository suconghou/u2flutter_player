import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'controller_widget.dart';
import 'video_player_control.dart';
import 'video_player_pan.dart';

final playerRouteObserver = RouteObserver<ModalRoute<void>>();

class PlayerOpts {
  const PlayerOpts(this.url);
  final String url;
}

class _WakeLock {
  static var _count = 0;

  static void retain() {
    _count++;
    if (_count == 1) unawaited(WakelockPlus.enable());
  }

  static void release() {
    if (_count == 0) return;
    _count--;
    if (_count == 0) unawaited(WakelockPlus.disable());
  }
}

class _PlayerEntry {
  _PlayerEntry(this.controller, this.url);
  final VideoPlayerController controller;
  final String url;
  Future<void>? initializing;

  Future<void> ensureInitialized() {
    if (controller.value.isInitialized) return Future.value();
    return initializing ??= controller.initialize().whenComplete(() {
      initializing = null;
    });
  }
}

class _Players {
  _Players._();
  static final _live = <VideoPlayerController, _PlayerEntry>{};
  static final _pendingByUrl = <String, _PlayerEntry>{};

  static String canonicalUrl(String url) => Uri.parse(url).toString();

  static VideoFormat formatHint(String url) {
    final u = url.toLowerCase();
    if (u.contains('mpd')) return VideoFormat.dash;
    if (u.contains('m3u8') || u.contains('hls')) return VideoFormat.hls;
    return VideoFormat.other;
  }

  static VideoPlayerController acquire(String url) {
    final key = canonicalUrl(url);
    final pending = _pendingByUrl.remove(key);
    if (pending != null && !pending.controller.value.hasError) {
      _live[pending.controller] = pending;
      return pending.controller;
    }
    if (pending != null) unawaited(pending.controller.dispose());

    final controller = VideoPlayerController.networkUrl(
      Uri.parse(url),
      formatHint: formatHint(url),
    );
    _live[controller] = _PlayerEntry(controller, key);
    return controller;
  }

  static Future<void> ensureInitialized(VideoPlayerController controller) {
    final entry =
        _live[controller] ??
        _pendingByUrl.values
            .where((e) => identical(e.controller, controller))
            .firstOrNull;
    if (entry != null) return entry.ensureInitialized();
    if (controller.value.isInitialized) return Future.value();
    return controller.initialize();
  }

  static void release(VideoPlayerController controller) {
    final entry = _live.remove(controller);
    if (entry == null) {
      unawaited(controller.pause());
      unawaited(controller.dispose());
      return;
    }
    final stale = _pendingByUrl.remove(entry.url);
    if (stale != null && !identical(stale, entry)) {
      unawaited(stale.controller.dispose());
    }
    _pendingByUrl[entry.url] = entry;
    scheduleMicrotask(() {
      if (!identical(_pendingByUrl[entry.url], entry)) return;
      _pendingByUrl.remove(entry.url);
      unawaited(entry.controller.dispose());
    });
  }
}

class VideoPlayerUI extends StatefulWidget {
  const VideoPlayerUI({
    super.key,
    required this.opts,
    this.width = double.infinity,
    this.height = double.infinity,
    this.title = '',
  });

  factory VideoPlayerUI.network({
    Key? key,
    required String url,
    double width = double.infinity,
    double height = double.infinity,
    String title = '',
  }) {
    return VideoPlayerUI(
      key: key,
      opts: PlayerOpts(url),
      width: width,
      height: height,
      title: title,
    );
  }

  final PlayerOpts opts;
  final double width;
  final double height;
  final String title;

  @override
  State<VideoPlayerUI> createState() => _VideoPlayerUIState();
}

class _VideoPlayerUIState extends State<VideoPlayerUI> with RouteAware {
  final _controlKey = GlobalKey<VideoPlayerControlState>();
  late VideoPlayerController _controller;
  var _videoInit = false;
  var _videoError = false;
  var _renderAt = 0;
  var _loadId = 0;
  var _wakeHeld = false;
  var _resumeOnPop = false;
  var _enteredFullScreen = false;

  bool get _fullScreen =>
      MediaQuery.orientationOf(context) == Orientation.landscape;

  @override
  void initState() {
    super.initState();
    _controller = _Players.acquire(widget.opts.url);
    _videoInit = _controller.value.isInitialized;
    _videoError = _controller.value.hasError;
    _syncWake();
    _load(
      autoplay: !_controller.value.isInitialized || _controller.value.isPlaying,
    );
  }

  @override
  void didUpdateWidget(covariant VideoPlayerUI oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.opts.url != widget.opts.url) {
      _controller.removeListener(_onTick);
      _setWake(false);
      _Players.release(_controller);
      _controller = _Players.acquire(widget.opts.url);
      setState(() {
        _videoInit = false;
        _videoError = false;
      });
      _load(autoplay: true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) playerRouteObserver.subscribe(this, route);
  }

  @override
  void didPushNext() {
    if (_controller.value.isPlaying) {
      _resumeOnPop = true;
      unawaited(_controller.pause());
    }
  }

  @override
  void didPopNext() {
    if (!_resumeOnPop) return;
    _resumeOnPop = false;
    final value = _controller.value;
    if (value.isInitialized && !value.hasError && !value.isCompleted) {
      unawaited(_controller.play());
    }
  }

  @override
  void dispose() {
    playerRouteObserver.unsubscribe(this);
    _controller.removeListener(_onTick);
    _setWake(false);
    _Players.release(_controller);
    if (_enteredFullScreen) {
      unawaited(
        SystemChrome.setPreferredOrientations(DeviceOrientation.values),
      );
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final full = _fullScreen;
    if (full) _enteredFullScreen = true;
    final size = MediaQuery.sizeOf(context);
    return SafeArea(
      top: !full,
      bottom: !full,
      left: !full,
      right: !full,
      child: SizedBox(
        width: full ? size.width : widget.width,
        height: full ? size.height : widget.height,
        child: ControllerWidget(
          controlKey: _controlKey,
          controller: _controller,
          videoInit: _videoInit,
          title: widget.title,
          child: VideoPlayerPan(
            child: ColoredBox(
              color: Colors.black,
              child: Center(child: _surface()),
            ),
          ),
        ),
      ),
    );
  }

  Widget _surface() {
    if (_videoError && !_videoInit) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '加载出错${_controller.value.errorDescription ?? ''}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            TextButton(
              onPressed: _retry,
              child: const Text('重试', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }
    if (_videoInit) {
      final ratio = _controller.value.aspectRatio;
      return Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: AspectRatio(
              aspectRatio: ratio == 0 ? 16 / 9 : ratio,
              child: VideoPlayer(_controller),
            ),
          ),
          if (_videoError)
            const ColoredBox(
              color: Color(0x99000000),
              child: Center(
                child: Text('播放出错', style: TextStyle(color: Colors.white)),
              ),
            ),
        ],
      );
    }
    return const SizedBox(
      width: 30,
      height: 30,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }

  void _retry() {
    _controller.removeListener(_onTick);
    _setWake(false);
    _Players.release(_controller);
    _controller = _Players.acquire(widget.opts.url);
    setState(() {
      _videoInit = false;
      _videoError = false;
    });
    _load(autoplay: true);
  }

  Future<void> _load({required bool autoplay}) async {
    final id = ++_loadId;
    final c = _controller;
    c.removeListener(_onTick);
    c.addListener(_onTick);
    try {
      await _Players.ensureInitialized(c);
      if (!mounted || id != _loadId || !identical(_controller, c)) return;
      setState(() {
        _videoInit = c.value.isInitialized;
        _videoError = c.value.hasError;
      });
      _publishPosition();
      if (autoplay && c.value.isInitialized && !c.value.hasError) {
        await c.play();
      }
      _syncWake();
    } catch (_) {
      if (!mounted || id != _loadId || !identical(_controller, c)) return;
      setState(() {
        _videoInit = false;
        _videoError = true;
      });
      _syncWake();
    }
  }

  void _onTick() {
    if (!mounted) {
      _controller.removeListener(_onTick);
      return;
    }
    final value = _controller.value;
    _syncWake();
    if (value.hasError) {
      if (!_videoError) {
        setState(() => _videoError = true);
      }
      return;
    }
    if ((value.isInitialized || value.isPlaying) && !_videoInit) {
      setState(() => _videoInit = true);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _renderAt < 200) return;
    _renderAt = now;
    if (value.isPlaying &&
        value.duration > Duration.zero &&
        value.position >= value.duration) {
      unawaited(_controller.pause());
    }
    _publishPosition();
  }

  void _publishPosition() {
    final value = _controller.value;
    _controlKey.currentState?.setPosition(
      position: value.position,
      totalDuration: value.duration,
    );
  }

  void _syncWake() => _setWake(_controller.value.isPlaying);

  void _setWake(bool on) {
    if (on == _wakeHeld) return;
    _wakeHeld = on;
    if (on) {
      _WakeLock.retain();
    } else {
      _WakeLock.release();
    }
  }
}
