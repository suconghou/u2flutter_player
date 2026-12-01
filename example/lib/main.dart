import 'package:material_ui/material_ui.dart';
import 'package:u2flutter_player/u2flutter_player.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PlayerExampleApp());
}

class PlayerExampleApp extends StatelessWidget {
  const PlayerExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'u2flutter_player',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
      ),
      home: const VideoPage(),
    );
  }
}

class VideoPage extends StatefulWidget {
  const VideoPage({super.key});

  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  final _url = TextEditingController();
  var _playing = '';

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  void _load() {
    final value = _url.text.trim();
    if (value.isEmpty) return;
    setState(() => _playing = value);
  }

  @override
  Widget build(BuildContext context) {
    final player = _playing.isEmpty
        ? const ColoredBox(
            color: Colors.black,
            child: Center(
              child: Text('输入播放地址', style: TextStyle(color: Colors.white70)),
            ),
          )
        : VideoPlayerUI(opts: PlayerOpts(_playing), title: 'Demo');

    if (MediaQuery.orientationOf(context) == Orientation.landscape &&
        _playing.isNotEmpty) {
      return Scaffold(body: SizedBox.expand(child: player));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('u2flutter_player')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AspectRatio(aspectRatio: 16 / 9, child: player),
          const SizedBox(height: 16),
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              hintText: 'http 或 https 播放地址',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _load(),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _load, child: const Text('播放')),
        ],
      ),
    );
  }
}
