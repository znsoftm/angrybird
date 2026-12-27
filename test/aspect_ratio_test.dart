import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:angry_birds/game/levels.dart';
import 'package:angry_birds/game/painter.dart';
import 'package:angry_birds/game/progress.dart';
import 'package:angry_birds/game/viewport.dart';
import 'package:angry_birds/screens/game_screen.dart';

// 自适应视口：任意宽高比下不抛异常、画布铺满、地面贴底、世界坐标可往返映射。
void main() {
  const sizes = <Size>[
    Size(2400, 1080), // 20:9 手机
    Size(1920, 1200), // 16:10 平板
    Size(1024, 768), // 4:3
    Size(1080, 1080), // 1:1
    Size(1600, 900), // 16:9
  ];
  for (final s in sizes) {
    testWidgets('宽高比 ${s.width.toInt()}x${s.height.toInt()} 可正常渲染', (
      tester,
    ) async {
      tester.view.physicalSize = s;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(home: GameScreen(levelIndex: 0)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);

      final f = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is GamePainter,
      );
      expect(tester.getSize(f.first), s);

      final v = GameViewport.fit(s);
      // 16:9 世界必须完整可见（等比 contain，不裁切）
      expect(v.right - v.left, greaterThanOrEqualTo(kWorldW - 0.001));
      expect(v.bottom - v.top, greaterThanOrEqualTo(kWorldH - 0.001));
      // 地面贴屏幕下沿：世界底部 y=kWorldH 映射到屏幕底部
      expect((kWorldH - v.top) * v.scale, closeTo(s.height, 0.5));
      // 往返映射误差 < 1e-6
      final back = v.screenToWorld(Offset(123.4, 456.7));
      expect(back.x, closeTo(123.4 / v.scale + v.left, 1e-6));
      expect(back.y, closeTo(456.7 / v.scale + v.top, 1e-6));

      // 拖拽发射一次，全程无异常
      final anchor = Offset(
        (kAnchorX - v.left) * v.scale,
        (kAnchorY - v.top) * v.scale,
      );
      final g = await tester.startGesture(anchor);
      await g.moveBy(Offset(-80 * v.scale, 70 * v.scale));
      await tester.pump(const Duration(milliseconds: 50));
      await g.up();
      for (int i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(tester.takeException(), isNull);
      GameProgress.reset();
    });
  }
}
