import 'package:flutter_test/flutter_test.dart';
import 'package:angry_birds/game/game.dart';
import 'package:angry_birds/game/vec.dart';
import 'package:angry_birds/game/levels.dart';

void main() {
  test('diag', () {
    final g = Game(2);
    g.pointerDown(V2(kAnchorX, kAnchorY));
    g.pointerMove(V2(kAnchorX - 60, kAnchorY + 20));
    print('dragPos=${g.dragPos.x},${g.dragPos.y} pull=${g.pull.x},${g.pull.y}');
    final pts = g.previewTrajectory();
    print('N=${pts.length} exit=${g.trajExit}');
    for (int i = 0; i < 6 && i < pts.length; i++) {
      print(
        'pred[${i}]=(${pts[i].x.toStringAsFixed(1)},${pts[i].y.toStringAsFixed(1)})',
      );
    }
    print(
      'pred last=(${pts.last.x.toStringAsFixed(1)},${pts.last.y.toStringAsFixed(1)})',
    );
    g.pointerUp();
    final b = g.flyingBird!;
    print(
      'vel0=(${b.vel.x},${b.vel.y}) pos=(${b.pos.x},${b.pos.y}) r=${b.radius}',
    );
    for (int f = 0; f < 200; f++) {
      g.update(1 / 240);
      if (f < 5 || f % 20 == 0) {
        print(
          'f$f pos=(${b.pos.x.toStringAsFixed(1)},${b.pos.y.toStringAsFixed(1)}) vel=(${b.vel.x.toStringAsFixed(1)},${b.vel.y.toStringAsFixed(1)}) alive=${g.flyingBird != null}',
        );
      }
      if (g.flyingBird != b) {
        print('lost at frame $f');
        break;
      }
    }
  });
}
