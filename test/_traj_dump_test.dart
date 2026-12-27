import 'package:flutter_test/flutter_test.dart';
import 'package:angry_birds/game/game.dart';
import 'package:angry_birds/game/vec.dart';
import 'package:angry_birds/game/levels.dart';

void main() {
  test('dump trajectory sweep', () {
    for (final d in const [
      [30.0, 30.0],
      [40.0, 60.0],
      [50.0, 90.0],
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
    ]) {
      final g = Game(0);
      g.dragging = true;
      g.dragPos = V2(kAnchorX - d[0], kAnchorY + d[1]);
      final pts = g.previewTrajectory();
      if (pts.isEmpty) {
        print('drag $d -> empty');
        continue;
      }
      final l = pts.last;
      print(
        'drag=$d pull=${g.pull.length.toStringAsFixed(0)} N=${pts.length} end=(${l.x.toStringAsFixed(0)},${l.y.toStringAsFixed(0)})',
      );
    }
  });
}
