import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:angry_birds/game/entities.dart';
import 'package:angry_birds/game/game.dart';
import 'package:angry_birds/game/levels.dart';
import 'package:angry_birds/game/vec.dart';

/// 以给定拉弓向量（相对锚点的偏移）发射一只鸟，并模拟到该回合结束。
GamePhase _shoot(Game g, double offX, double offY) {
  final anchor = V2(kAnchorX, kAnchorY);
  g.pointerDown(anchor);
  g.pointerMove(V2(kAnchorX + offX, kAnchorY + offY));
  g.pointerUp();
  for (int i = 0; i < 60 * 14; i++) {
    g.update(1 / 60);
    if (g.phase == GamePhase.aiming ||
        g.phase == GamePhase.won ||
        g.phase == GamePhase.lost) {
      break;
    }
  }
  return g.phase;
}

int _pigsLeft(Game g) =>
    g.phys.circles.where((c) => c.kind == CircleKind.pig).length;

void main() {
  test('所有关卡初始 pigs 数和结构正常', () {
    for (int i = 0; i < kLevels.length; i++) {
      final g = Game(i);
      expect(g.level.pigs.isNotEmpty, true, reason: 'level $i 没有猪');
      expect(g.level.birds.isNotEmpty, true, reason: 'level $i 没有鸟');
      expect(g.phys.boxes.isNotEmpty, true, reason: 'level $i 没有建筑');
      expect(g.phase, GamePhase.aiming);
    }
  });

  test('随机对局模拟：无异常，且至少第 1 关可通关', () {
    final rnd = math.Random(20261224);
    final wins = List<int>.filled(kLevels.length, 0);
    final killed = List<int>.filled(kLevels.length, 0);
    final trials = 600 ~/ kLevels.length;
    for (int li = 0; li < kLevels.length; li++) {
      for (int t = 0; t < trials; t++) {
        final g = Game(li);
        final totalPigs = _pigsLeft(g);
        int guard = 0;
        while (!g.isOver && guard++ < 10) {
          final a = 0.12 + rnd.nextDouble() * 1.3; // 拉弓角度（向上为主）
          final len = 95 + rnd.nextDouble() * (kMaxPull - 95);
          // 拖拽点位于锚点左下，发射速度方向为右上方
          final offX = -math.cos(a) * len;
          final offY = math.sin(a) * len;
          final ph = _shoot(g, offX, offY);
          if (ph == GamePhase.flying) {
            // 卡在飞行态：强制超时
            break;
          }
        }
        final left = _pigsLeft(g);
        if (left < totalPigs) killed[li]++;
        if (g.phase == GamePhase.won) wins[li]++;
      }
    }
    // ignore: avoid_print
    print('模拟结果 wins=$wins 至少击杀=$killed / $trials');
    expect(wins[0] + wins[1], greaterThan(0), reason: '前两关应存在可通关的击打');
    expect(killed.every((k) => k > 0), true, reason: '每关都应能被随机击打命中');
  });
}
