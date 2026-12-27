import 'package:flutter_test/flutter_test.dart';
import 'package:angry_birds/game/entities.dart';
import 'package:angry_birds/game/game.dart';
import 'package:angry_birds/game/levels.dart';

int _pigs(Game g) =>
    g.phys.circles.where((c) => c.kind == CircleKind.pig).length;

void main() {
  test('关卡静置 30 秒不会自行倒塌或伤害猪', () {
    for (int i = 0; i < kLevels.length; i++) {
      final g = Game(i);
      final pigs0 = _pigs(g);
      final boxes0 = g.phys.boxes.length;
      expect(pigs0, kLevels[i].pigs.length, reason: 'level $i 初始猪数');
      for (int f = 0; f < 60 * 30; f++) {
        g.update(1 / 60);
      }
      expect(g.phase, GamePhase.aiming, reason: 'level $i 静置后应仍在瞄准');
      expect(_pigs(g), pigs0, reason: 'level $i 静置后不应有猪自行死亡');
      expect(g.phys.boxes.length, boxes0, reason: 'level $i 静置后不应有方块自行损毁');
      for (final b in g.phys.boxes) {
        expect(
          b.hp,
          b.maxHp,
          reason: 'level $i 静置不应消耗方块耐久（hp=${b.hp}/${b.maxHp}）',
        );
      }
    }
  });
}
