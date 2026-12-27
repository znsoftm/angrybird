import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:angry_birds/game/game.dart';
import 'package:angry_birds/game/painter.dart';
import 'package:angry_birds/game/levels.dart';
import 'package:angry_birds/game/vec.dart';

void main() {
  test('paint during flight / impact does not throw', () {
    final g = Game(0);
    final anchor = V2(kAnchorX, kAnchorY);
    g.pointerDown(anchor);
    g.pointerMove(V2(kAnchorX - 110, kAnchorY + 110));
    g.pointerUp();
    for (int f = 0; f < 900; f++) {
      g.update(1 / 60);
      final rec = PictureRecorder();
      final canvas = Canvas(rec);
      try {
        GamePainter(g).paint(canvas, const Size(1600, 900));
      } catch (e, st) {
        fail(
          'paint threw at frame $f (phase=${g.phase}): $e\n${st.toString().split('\n').take(8).join('\n')}',
        );
      }
      rec.endRecording();
    }
  });
}
