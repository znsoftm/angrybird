import 'dart:ui';

import 'vec.dart';

/// 方块材质。
enum BlockMaterial { wood, stone, ice }

extension MaterialInfo on BlockMaterial {
  double get density => switch (this) {
        BlockMaterial.wood => 0.60,
        BlockMaterial.stone => 1.70,
        BlockMaterial.ice => 0.45,
      };

  double get maxHp => switch (this) {
        BlockMaterial.wood => 62,
        BlockMaterial.stone => 230,
        BlockMaterial.ice => 26,
      };

  int get points => switch (this) {
        BlockMaterial.wood => 500,
        BlockMaterial.stone => 700,
        BlockMaterial.ice => 300,
      };

  Color get baseColor => switch (this) {
        BlockMaterial.wood => const Color(0xFFC98A4B),
        BlockMaterial.stone => const Color(0xFF9AA3AD),
        BlockMaterial.ice => const Color(0xFF9FD9F2),
      };

  Color get darkColor => switch (this) {
        BlockMaterial.wood => const Color(0xFF8E5A28),
        BlockMaterial.stone => const Color(0xFF5F6771),
        BlockMaterial.ice => const Color(0xFF4F9FC4),
      };
}

/// 小鸟种类：红鸟（普通）、黄鸟（加速）、黑鸟（爆炸）。
enum BirdType { red, yellow, black }

enum CircleKind { bird, pig }

/// 方块（AABB 刚体）。
class BoxBody {
  final V2 pos;
  final V2 vel;
  final double w;
  final double h;
  final BlockMaterial mat;
  final double mass;
  final double maxHp;
  double hp;
  final int seed;

  bool alive = true;
  bool sleeping = true;
  double restTimer = 0;
  double hitFlash = 0;

  BoxBody(this.pos, this.w, this.h, this.mat)
      : vel = V2.zero(),
        seed = (pos.x * 13 + pos.y * 7 + w * 3 + h * 5).toInt(),
        mass = w * h * mat.density / 1000.0,
        maxHp = mat.maxHp,
        hp = mat.maxHp;

  double get left => pos.x - w / 2;
  double get right => pos.x + w / 2;
  double get top => pos.y - h / 2;
  double get bottom => pos.y + h / 2;
}

/// 圆形刚体：小鸟或猪。
class CircleBody {
  final CircleKind kind;
  final BirdType birdType;
  final V2 pos;
  final V2 vel;
  final double radius;
  final double mass;
  final double maxHp;
  double hp;

  double angle = 0;
  bool alive = true;
  bool usedAbility = false;
  bool grounded = false;
  double restTimer = 0;
  double age = 0;
  double hitFlash = 0;

  CircleBody.bird(this.birdType, V2 p, V2 v, this.radius)
      : kind = CircleKind.bird,
        pos = p,
        vel = v,
        mass = switch (birdType) {
          BirdType.red => 1.60,
          BirdType.yellow => 1.25,
          BirdType.black => 2.20,
        },
        maxHp = 100,
        hp = 100;

  CircleBody.pig(V2 p, double r)
      : kind = CircleKind.pig,
        birdType = BirdType.red,
        pos = p,
        vel = V2.zero(),
        radius = r,
        mass = 1.0,
        maxHp = 24,
        hp = 24;
}

/// 碎片粒子。
class Particle {
  final V2 pos;
  final V2 vel;
  final double size;
  final Color color;
  double life;
  final double maxLife;
  double rot;
  final double spin;

  Particle(this.pos, this.vel, this.size, this.color, this.life, this.rot,
      this.spin)
      : maxLife = life;
}

/// 飘字（得分）。
class FloatText {
  final String text;
  final V2 pos;
  final Color color;
  double life;
  final double maxLife;

  FloatText(this.text, this.pos, this.color, {this.life = 1.1})
      : maxLife = life;
}
