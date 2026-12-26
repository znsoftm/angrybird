import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:angry_birds/game/game.dart';
import 'package:angry_birds/game/painter.dart';
import 'package:angry_birds/game/levels.dart';
import 'package:angry_birds/game/progress.dart';
import 'package:angry_birds/game/vec.dart';
import 'package:angry_birds/screens/game_screen.dart';

Future<void> _paint(Game g) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  GamePainter(g).paint(canvas, const Size(1600, 900));
  final img = await rec.endRecording().toImage(400, 225);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  expect(bytes, isNotNull);
  img.dispose();
}

void main() {
  test('绘制器在瞄准/拉弓/飞行/爆炸/胜利各状态都能出图', () async {
    final g = Game(0);
    await _paint(g); // 初始瞄准

    g.pointerDown(V2(kAnchorX, kAnchorY));
    g.pointerMove(V2(kAnchorX - 90, kAnchorY + 70));
    await _paint(g); // 拉弓 + 轨迹预览
    g.pointerUp();
    for (int i = 0; i < 12; i++) {
      g.update(1 / 60);
    }
    await _paint(g); // 飞行

    // 强制进入爆炸与结算
    for (int i = 0; i < 400 && g.phase == GamePhase.flying; i++) {
      g.update(1 / 60);
    }
    for (int i = 0; i < 60 * 30; i++) {
      g.update(1 / 60);
    }
    await _paint(g);
    expect(g.phase == GamePhase.aiming || g.isOver, true);
    GameProgress.reset();
  });

  testWidgets('游戏画面：拖拽弹弓能发射小鸟', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: GameScreen(levelIndex: 0)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(GameScreen), findsOneWidget);

    // 约 16:9，画布铺满 1600x900 → 世界坐标即屏幕坐标
    final gesture = await tester.startGesture(
        Offset(kAnchorX, kAnchorY - 5));
    await gesture.moveBy(const Offset(-100, 80));
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.moveBy(const Offset(-10, 8));
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 100));
    for (int i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    GameProgress.reset();
  });
}
