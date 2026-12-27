import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:angry_birds/game/game.dart';
import 'package:angry_birds/game/levels.dart';
import 'package:angry_birds/game/vec.dart';

// 临时测量脚本：只打印数据，用于核对轨迹提示的可读性与预测精度。
void main() {
  test('trajectory metrics', () {
    for (final ratio in [0.25, 0.55, 1.0]) {
      final g = Game(0);
      final len = kMaxPull * ratio;
      final pull = V2(-len * 0.72, len * 0.69); // 约 44° 仰角
      g.pointerDown(V2(kAnchorX, kAnchorY));
      g.pointerMove(V2(kAnchorX + pull.x, kAnchorY + pull.y));
      final pts = g.previewTrajectory();
      final gaps = <double>[];
      for (int i = 1; i < pts.length; i++) {
        gaps.add((pts[i] - pts[i - 1]).length);
      }
      final gapMin = gaps.reduce(math.min);
      final gapMax = gaps.reduce(math.max);
      final gapAvg = gaps.reduce((a, b) => a + b) / gaps.length;
      final n = pts.length;
      String fmt(double v) => v.toStringAsFixed(1);
      // 点半径 11→6，透明度 .96→.66（见 painter._drawTrajectory）
      final rMin = 11.0 - 5.0;
      final rMax = 11.0 - 5.0 * (n - 1 <= 0 ? 0.0 : (n - 2) / (n - 1));
      print(
        'ratio=$ratio n=$n gap min/avg/max=${fmt(gapMin)}/${fmt(gapAvg)}/${fmt(gapMax)} '
        'r=${fmt(rMax)}→${fmt(rMin)} alpha=0.96→0.66 '
        'first=(${fmt(pts.first.x)},${fmt(pts.first.y)}) last=(${fmt(pts.last.x)},${fmt(pts.last.y)})',
      );
      expect(n, greaterThanOrEqualTo(10));
      expect(gapMin, greaterThanOrEqualTo(kTrajGap - 0.01));
      expect(gapMax, lessThan(kTrajGap * 1.6));
      g.pointerUp();
      expect(g.phase, GamePhase.flying);

      // 预测 vs 实际：逐帧记录小鸟中心，量每个预览点到实际航迹的最短距离。
      final actual = <V2>[];
      for (int i = 0; i < 200 && g.flyingBird != null; i++) {
        actual.add(V2(g.flyingBird!.pos.x, g.flyingBird!.pos.y));
        g.update(1 / 60);
      }
      double worst = 0;
      for (final p in pts) {
        var best = double.infinity;
        for (final a in actual) {
          final d = (a - p).length;
          if (d < best) best = d;
        }
        if (best > worst) worst = best;
      }
      print(
        '  actual samples=${actual.length} preview-vs-actual worst=±${fmt(worst)}px '
        'lastPreviewY=${fmt(pts.last.y)}',
      );
    }
  });
}
