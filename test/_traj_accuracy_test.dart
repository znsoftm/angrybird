import 'package:flutter_test/flutter_test.dart';
import 'package:angry_birds/game/game.dart';
import 'package:angry_birds/game/vec.dart';
import 'package:angry_birds/game/levels.dart';
import 'package:angry_birds/game/entities.dart';

bool _touch(Game g, V2 p, double r) {
  for (final b in g.phys.boxes) {
    if (!b.alive) continue;
    final cx = p.x.clamp(b.left, b.right).toDouble();
    final cy = p.y.clamp(b.top, b.bottom).toDouble();
    final dx = p.x - cx, dy = p.y - cy;
    if (dx * dx + dy * dy <= r * r) return true;
  }
  for (final c in g.phys.circles) {
    if (!c.alive || c.kind != CircleKind.pig) continue;
    final dx = p.x - c.pos.x, dy = p.y - c.pos.y;
    final rr = r + c.radius;
    if (dx * dx + dy * dy <= rr * rr) return true;
  }
  return false;
}

void main() {
  test('predicted landing vs actual first contact', () {
    var n = 0, hit = 0;
    for (final li in [0, 1, 2, 3]) {
      for (final d in const [
        [40.0, 60.0],
        [60.0, 70.0],
        [70.0, 40.0],
        [90.0, 30.0],
        [90.0, 60.0],
        [100.0, 60.0],
        [100.0, 90.0],
        [110.0, 50.0],
        [120.0, 40.0],
        [130.0, 60.0],
        [100.0, 20.0],
        [60.0, 20.0],
        [30.0, 80.0],
        [80.0, 80.0],
        [50.0, 30.0],
      ]) {
        final g = Game(li);
        g.pointerDown(V2(kAnchorX, kAnchorY));
        g.pointerMove(V2(kAnchorX - d[0], kAnchorY + d[1]));
        final r = birdRadiusOf(g.currentBirdType ?? BirdType.red);
        final pts = g.previewTrajectory();
        final exit = g.trajExit;
        if (pts.isEmpty || exit) continue;
        final pred = pts.last;
        g.pointerUp();
        V2? actual;
        var pvx = 0.0, pvy = 0.0, ppx = 0.0, ppy = 0.0;
        var have = false;
        for (int f = 0; f < 3000; f++) {
          g.update(1 / 240);
          final b = g.flyingBird;
          if (b == null) break;
          if (have) {
            final dvx = b.vel.x - pvx, dvy = b.vel.y - pvy;
            final dv = dvx * dvx + dvy * dvy;
            final sv = pvx * pvx + pvy * pvy;
            if (dv > 0.02 * sv + 400) {
              actual = V2(ppx, ppy);
              break;
            }
          }
          pvx = b.vel.x;
          pvy = b.vel.y;
          ppx = b.pos.x;
          ppy = b.pos.y;
          have = true;
        }
        if (actual == null) continue;
        n++;
        final err = (actual - pred).length;
        if (err < 24) hit++;
        if (err > 10) {
          print(
            'L$li drag=$d pred=(${pred.x.toStringAsFixed(0)},${pred.y.toStringAsFixed(0)}) '
            'actual=(${actual.x.toStringAsFixed(0)},${actual.y.toStringAsFixed(0)}) err=${err.toStringAsFixed(1)}',
          );
        }
      }
    }
    print('accuracy: $hit/$n within 24px');
  });
}
