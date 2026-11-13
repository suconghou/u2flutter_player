import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_u2flutter_player/main.dart';
import 'package:u2flutter_player/u2flutter_player.dart';

void main() {
  testWidgets('example app builds', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const PlayerExampleApp());
    expect(find.byType(VideoPlayerUI), findsOneWidget);
    expect(find.text('u2flutter_player'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
