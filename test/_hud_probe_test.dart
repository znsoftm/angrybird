import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:angry_birds/screens/game_screen.dart';

void main() {
  for (final w in [320.0, 360.0, 390.0, 412.0, 520.0, 844.0, 1280.0]) {
    testWidgets('hud $w', (tester) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = Size(w * 2, (w < 600 ? 844 : 800) * 2);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(home: const GameScreen(levelIndex: 0)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
      final items = <String>[];
      for (final e in find.byType(Text).evaluate()) {
        final r = e.renderObject as RenderBox;
        final o = r.localToGlobal(Offset.zero);
        final t = (e.widget as Text).data ?? '';
        if (o.dy < 80)
          items.add(
            '"$t"@${o.dx.toStringAsFixed(0)},${o.dy.toStringAsFixed(0)} ${r.size.width.toStringAsFixed(0)}x${r.size.height.toStringAsFixed(0)}',
          );
      }
      print('HUD w=$w -> ${items.join(' | ')}');
    });
  }
}
