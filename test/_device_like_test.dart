import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:angry_birds/screens/game_screen.dart';

void main() {
  for (final dpr in [1.0, 2.0, 2.5]) {
    testWidgets('device-like launch dpr=$dpr', (tester) async {
      tester.view.physicalSize = const Size(1920, 1200);
      tester.view.devicePixelRatio = dpr;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(home: const GameScreen(levelIndex: 0)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      print(
        'dpr=$dpr size=${tester.view.physicalSize / tester.view.devicePixelRatio}',
      );

      // locate game area rect via find.byType(CustomPaint)
      final cps = find.byType(CustomPaint);
      for (var i = 0; i < cps.evaluate().length; i++) {
        final size = tester.getSize(cps.at(i));
        final tl = tester.getTopLeft(cps.at(i));
        print('cp[$i] $tl $size');
      }

      // slingshot anchor in world coords 1600x900
      Rect rect = Rect.zero;
      for (var i = 0; i < cps.evaluate().length; i++) {
        final sz = tester.getSize(cps.at(i));
        if (sz.width > 500 &&
            sz.width / sz.height > 1.7 &&
            sz.width / sz.height < 1.8) {
          rect = tester.getRect(cps.at(i));
        }
      }
      double tx(double wx) => rect.left + wx / 1600 * rect.width;
      double ty(double wy) => rect.top + wy / 900 * rect.height;
      final start = Offset(tx(300), ty(690));
      print('start=$start rect=$rect');
      final g = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 16));
      for (var k = 1; k <= 12; k++) {
        await g.moveTo(start + Offset(-8.0 * k, 6.0 * k));
        await tester.pump(const Duration(milliseconds: 16));
        final e = tester.takeException();
        if (e != null) print('EXC during drag k=$k: $e');
      }
      await g.up();
      await tester.pump(const Duration(milliseconds: 16));
      final e0 = tester.takeException();
      if (e0 != null) print('EXC after up: $e0');
      for (var f = 0; f < 120; f++) {
        await tester.pump(const Duration(milliseconds: 16));
        final e = tester.takeException();
        if (e != null) {
          print('EXC frame=$f: $e');
          break;
        }
      }
    });
  }
}
