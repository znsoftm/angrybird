import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:angry_birds/game/entities.dart';
import 'package:angry_birds/game/game.dart';
import 'package:angry_birds/game/levels.dart';
import 'package:angry_birds/game/vec.dart';

/// 以给定拖拽偏移发射一只鸟并模拟到该回合结束。
GamePhase _shoot(Game g, double offX, double offY) {
  final anchor = V2(kAnchorX, kAnchorY);
  g.pointerDown(anchor);
  g.pointerMove(V2(kAnchorX + offX, kAnchorY + offY));
  g.pointerUp();
  for (int i = 0; i < 60 * 16; i++) {
    g.update(1 / 60);
    if (g.phase == GamePhase.aiming ||
        g.phase == GamePhase.won ||
        g.phase == GamePhase.lost) {
      break;
    }
  }
  return g.phase;
}

double _stateValue(Game g, int pigs0) {
  final pigs = g.phys.circles.where((c) => c.kind == CircleKind.pig).length;
  var hp = 0.0;
  for (final b in g.phys.boxes) {
    if (b.alive) hp += b.hp / b.maxHp * 0.35;
  }
  return (pigs0 - pigs) * 10.0 - hp;
}

/// 贪心求解：每一步在候选拉弓参数中挑当前局面最优的一发。
({bool won, int birdsUsed}) _solve(int level, {int grid = 15}) {
  final probe = Game(level);
  final pigs0 = probe.phys.circles
      .where((c) => c.kind == CircleKind.pig)
      .length;
  final maxTurns = probe.level.birds.length;
  final moves = <List<double>>[];
  for (int t = 0; t < maxTurns; t++) {
    List<double>? best;
    double bestVal = -1e9;
    for (int i = 0; i < grid; i++) {
      final a = 0.15 + i * (1.25 / (grid - 1));
      for (final ratio in const [0.8, 1.0]) {
        final len = kMaxPull * ratio;
        final off = [-math.cos(a) * len, math.sin(a) * len];
        final g = Game(level);
        for (final m in moves) {
          _shoot(g, m[0], m[1]);
          if (g.isOver) break;
        }
        if (g.isOver) break;
        _shoot(g, off[0], off[1]);
        final v = _stateValue(g, pigs0) + (g.phase == GamePhase.won ? 1000 : 0);
        if (v > bestVal) {
          bestVal = v;
          best = off;
        }
      }
    }
    if (best == null) break;
    moves.add(best);
    final g = Game(level);
    for (final m in moves) {
      _shoot(g, m[0], m[1]);
      if (g.isOver) break;
    }
    if (g.phase == GamePhase.won) return (won: true, birdsUsed: moves.length);
    if (g.phase == GamePhase.lost) break;
  }
  return (won: false, birdsUsed: moves.length);
}

void main() {
  test('贪心求解器通关评估', () {
    for (int li = 0; li < kLevels.length; li++) {
      final r = _solve(li);
      final lv = kLevels[li];
      // ignore: avoid_print
      print(
        'level ${li + 1} ${lv.name}/${lv.difficulty} birds=${lv.birds.length} '
        'greedy won=${r.won} used=${r.birdsUsed}',
      );
    }
  }, timeout: const Timeout(Duration(minutes: 8)));
}
