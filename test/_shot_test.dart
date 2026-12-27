import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:angry_birds/game/game.dart';
import 'package:angry_birds/game/levels.dart';
import 'package:angry_birds/game/painter.dart';
import 'package:angry_birds/game/vec.dart';

Future<void> _save(Game g, String path) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  GamePainter(g).paint(canvas, const Size(1600, 900));
  final img = await rec.endRecording().toImage(1600, 900);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  img.dispose();
}

void main() {
  test('render aiming shot', () async {
    final dir = Platform.environment['OUT_DIR'] ?? '/tmp';
    final g = Game(0);
    // 无轨迹的基准图（未拖拽）
    await _save(g, '$dir/aim_base.png');
    g.pointerDown(V2(kAnchorX, kAnchorY));
    final len = kMaxPull * 0.62;
    g.pointerMove(V2(kAnchorX - len * 0.72, kAnchorY + len * 0.69));
    final pts = g.previewTrajectory();
    File('$dir/aim_pts.txt').writeAsStringSync(
      pts
          .map((p) => '${p.x.toStringAsFixed(1)},${p.y.toStringAsFixed(1)}')
          .join('\n'),
    );
    await _save(g, '$dir/aim_pull.png');
  });
}
