import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:angry_birds/screens/game_screen.dart';

const double sw = 1920, sh = 1200;
const double gw = 1920,
    gh = 1080,
    gtop = -100; // 视口贴底：世界 1600x900 缩放 1.2，顶部多出 100 逻辑单位天空
const double scale = gw / 1600;

// 视口顶部是逻辑 y = gtop(-100)，所以屏幕 y = (y - gtop) * scale
Offset w2s(double x, double y) => Offset(x * scale, (y - gtop) * scale);

Future<void> shot(WidgetTester tester, GlobalKey key, String name) async {
  final boundary =
      key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  final img = await tester.runAsync(() => boundary.toImage(pixelRatio: 1.0));
  final bytes = await tester.runAsync(
    () => img!.toByteData(format: ui.ImageByteFormat.png),
  );
  File('/tmp/shots/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  print('SAVED $name ${bytes.lengthInBytes}');
}

void main() {
  testWidgets('visual check', (tester) async {
    tester.view.physicalSize = const Size(sw, sh);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(key: key, child: const GameScreen(levelIndex: 0)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    print('EXC1: ${tester.takeException()}');
    await shot(tester, key, 'v1_idle');

    // 手指按住弹弓上的小鸟，向后（左下）拉
    final anchor = w2s(250, 580);
    final g = await tester.startGesture(anchor);
    await tester.pump(const Duration(milliseconds: 16));
    final k = scale / 1.0;
    await g.moveTo(anchor + Offset(-70 * k, 45 * k));
    await tester.pump(const Duration(milliseconds: 16));
    await g.moveTo(anchor + Offset(-100 * k, 60 * k));
    await tester.pump(const Duration(milliseconds: 120));
    await shot(tester, key, 'v2_aim');

    await g.up();
    await tester.pump(const Duration(milliseconds: 250));
    await shot(tester, key, 'v3_fly');

    for (int i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
    await shot(tester, key, 'v4_after');

    await tester.pumpWidget(const SizedBox());
    print('EXC2: ${tester.takeException()}');
  });
}
