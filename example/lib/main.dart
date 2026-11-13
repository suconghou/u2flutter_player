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

class VideoPage extends StatelessWidget {
  const VideoPage({super.key});

  static const _url = 'https://share.suconghou.cn/video/mrHqzfjdpX8.mpd';

  @override
  Widget build(BuildContext context) {
    const player = VideoPlayerUI(opts: PlayerOpts(_url), title: 'Demo');
    if (MediaQuery.orientationOf(context) == Orientation.landscape) {
      return Scaffold(body: SizedBox.expand(child: player));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('u2flutter_player')),
      body: Center(
        child: AspectRatio(aspectRatio: 16 / 9, child: player),
      ),
    );
  }
}
