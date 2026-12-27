import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:angry_birds/game/levels.dart';
import 'package:angry_birds/game/painter.dart';
import 'package:angry_birds/game/progress.dart';
import 'package:angry_birds/game/viewport.dart';
import 'package:angry_birds/screens/game_screen.dart';

// 回归：平板 1920x1200 下，提示条消失后（得分>0）游戏画面不能被压扁，
// 画布始终铺满整屏，地面贴底。
void main() {
  testWidgets('平板尺寸：提示消失后游戏画布仍铺满', (tester) async {
    const s = Size(1920, 1200);
    tester.view.physicalSize = s;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: GameScreen(levelIndex: 0)));
    await tester.pump(const Duration(milliseconds: 100));

    Size areaSize() {
      final f = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is GamePainter,
      );
      expect(f, findsWidgets);
      return tester.getSize(f.first);
    }

    final before = areaSize();
    expect(before, s);

    // 按视口映射找到弹弓在屏幕上的位置，向后拉并发射
    final v = GameViewport.fit(s);
    final anchor = Offset(
      (kAnchorX - v.left) * v.scale,
      (kAnchorY - v.top) * v.scale,
    );
    final gesture = await tester.startGesture(anchor);
    await gesture.moveBy(Offset(-95 * v.scale, 85 * v.scale));
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.moveBy(Offset(-6 * v.scale, 6 * v.scale));
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 100));
    for (int i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.takeException(), isNull);

    final after = areaSize();
    expect(after, s, reason: '发射后画布尺寸变成了 $after');
    GameProgress.reset();
  });
}
