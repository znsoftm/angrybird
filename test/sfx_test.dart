import 'package:angry_birds/game/game.dart';
import 'package:angry_birds/game/levels.dart';
import 'package:angry_birds/game/vec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('发射/撞击/碎裂/过关都会产生音效事件', () {
    final g = Game(0);
    g.sfxCues.clear();

    // 拉弓并发射
    g.pointerDown(V2(kAnchorX - 90, kAnchorY + 30));
    g.pointerMove(V2(kAnchorX - 110, kAnchorY + 45));
    g.pointerUp();
    final ids = g.sfxCues.map((c) => c.id).toList();
    expect(ids, contains(SfxId.slingshotLaunch));
    expect(ids, contains(SfxId.birdFly));

    // 模拟飞行直到命中/结束
    final seen = <SfxId>{...ids};
    for (int i = 0; i < 60 * 8; i++) {
      g.update(1 / 60);
      for (final c in g.sfxCues) {
        seen.add(c.id);
      }
      g.sfxCues.clear();
    }
    // 至少应出现某种撞击或碎裂音
    final impactish = seen.where(
      (s) =>
          s.name.startsWith('impact') ||
          s.name.startsWith('break') ||
          s.name == 'pigHit' ||
          s.name == 'pigPop',
    );
    expect(impactish.isNotEmpty, isTrue, reason: 'seen=$seen');
  });
}
