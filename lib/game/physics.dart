import 'dart:math' as math;

import 'entities.dart';
import 'levels.dart';
import 'vec.dart';

/// 重力加速度（逻辑单位 / 秒²）。
const double kGravity = 1950;

const int kSubSteps = 4;

/// 一次撞击产生的伤害事件。
class ImpactEvent {
  final Object body;
  final double damage;
  final V2 point;
  ImpactEvent(this.body, this.damage, this.point);
}

class Physics {
  final List<BoxBody> boxes = [];
  final List<CircleBody> circles = [];
  final List<ImpactEvent> events = [];

  void addBox(BoxBody b) => boxes.add(b);
  void addCircle(CircleBody c) => circles.add(c);

  void clear() {
    boxes.clear();
    circles.clear();
    events.clear();
  }

  void step(double dt) {
    // dt 上限，防止掉帧导致穿透。
    double clamped = dt;
    if (clamped > 1 / 30) clamped = 1 / 30;
    final sub = clamped / kSubSteps;
    events.clear();
    for (int i = 0; i < kSubSteps; i++) {
      _subStep(sub);
    }
  }

  void _subStep(double dt) {
    // 1. 积分 + 地面
    for (final b in boxes) {
      if (!b.alive) continue;
      b.vel.y += kGravity * dt;
      b.pos.addScaled(b.vel, dt);
      b.hitFlash = math.max(0, b.hitFlash - dt);
    }
    for (final c in circles) {
      if (!c.alive) continue;
      c.vel.y += kGravity * dt;
      c.pos.addScaled(c.vel, dt);
      c.hitFlash = math.max(0, c.hitFlash - dt);
      c.angle += c.vel.x * dt / c.radius * 0.7;
      c.age += dt;
    }

    _resolveGround(dt);

    // 2. 碰撞检测与解算（两轮迭代提高稳定性）
    for (int iter = 0; iter < 2; iter++) {
      _resolveBB();
      _resolveCB();
      _resolveCC();
    }

    _resolveGroundConstraints();

    // 3. 静止判定：速度很小时清零，避免抖动。
    for (final b in boxes) {
      if (!b.alive) continue;
      if (b.vel.length < 14) {
        b.restTimer += dt;
        if (b.restTimer > 0.25) {
          b.vel.x = 0;
          b.vel.y = 0;
        }
      } else {
        b.restTimer = 0;
      }
    }
    for (final c in circles) {
      if (!c.alive) continue;
      if (c.vel.length < 10) {
        c.restTimer += dt;
        if (c.restTimer > 0.4) {
          c.vel.x = 0;
          c.vel.y = 0;
        }
      } else {
        c.restTimer = 0;
      }
    }
  }

  // ---------------------------------------------------------------- 地面
  void _resolveGround(double dt) {
    for (final b in boxes) {
      if (!b.alive) continue;
      if (b.bottom > kGroundTop) {
        final vy = b.vel.y;
        b.pos.y = kGroundTop - b.h / 2;
        if (vy > 0) {
          if (vy > 220) _groundImpact(b, b.mass * (vy - 160));
          b.vel.y = -vy * 0.06;
          if (b.vel.y.abs() < 25) b.vel.y = 0;
        }
        if (b.vel.y < 0) {
          b.vel.y *= 0.3;
        }
        _friction(b.vel, 1500 * dt * 0.5, 0);
      }
    }
    for (final c in circles) {
      if (!c.alive) continue;
      if (c.pos.y + c.radius > kGroundTop) {
        final vy = c.vel.y;
        c.pos.y = kGroundTop - c.radius;
        if (vy > 0) {
          if (c.kind == CircleKind.pig && vy > 240) {
            damageCircle(
              c,
              c.mass * (vy - 180) * 0.06,
              V2(c.pos.x, kGroundTop),
            );
          }
          c.vel.y = -vy * (c.kind == CircleKind.bird ? 0.15 : 0.1);
          if (c.vel.y.abs() < 25) c.vel.y = 0;
        }
        _friction(c.vel, 1100 * dt, 0);
      }
    }
  }

  void _resolveGroundConstraints() {
    // 夹在左墙内
    for (final b in boxes) {
      if (!b.alive) continue;
      if (b.left < 0) {
        b.pos.x = b.w / 2;
        if (b.vel.x < 0) b.vel.x = -b.vel.x * 0.1;
      }
    }
    for (final c in circles) {
      if (!c.alive) continue;
      if (c.pos.x - c.radius < 0) {
        c.pos.x = c.radius;
        if (c.vel.x < 0) c.vel.x = -c.vel.x * 0.2;
      }
      if (c.pos.x + c.radius > kWorldW) {
        c.pos.x = kWorldW - c.radius;
        if (c.vel.x > 0) c.vel.x = -c.vel.x * 0.2;
      }
    }
  }

  void _friction(V2 v, double decel, double dummy) {
    final sp = v.x.abs();
    if (sp > 0.0001) {
      final ns = math.max(0.0, sp - decel);
      v.x = v.x.isNegative ? -ns : ns;
    }
  }

  void _groundImpact(BoxBody b, double momentum) {
    final dmg = momentum * 0.02;
    if (dmg > 3) damageBox(b, dmg, V2(b.pos.x, b.bottom));
  }

  // ---------------------------------------------------------------- 方块-方块
  void _resolveBB() {
    final n = boxes.length;
    for (int i = 0; i < n; i++) {
      final a = boxes[i];
      if (!a.alive) continue;
      for (int j = i + 1; j < n; j++) {
        final b = boxes[j];
        if (!b.alive) continue;
        _collideBoxBox(a, b);
      }
    }
  }

  void _collideBoxBox(BoxBody a, BoxBody b) {
    final dx = b.pos.x - a.pos.x;
    final px = (a.w + b.w) / 2 - dx.abs();
    if (px <= 0) return;
    final dy = b.pos.y - a.pos.y;
    final py = (a.h + b.h) / 2 - dy.abs();
    if (py <= 0) return;

    double nx = 0, ny = 0, pen = 0;
    if (px < py) {
      nx = dx >= 0 ? 1 : -1;
      pen = px;
    } else {
      ny = dy >= 0 ? 1 : -1;
      pen = py;
    }

    final total = a.mass + b.mass;
    final ra = b.mass / total;
    final rb = a.mass / total;
    a.pos.x -= nx * pen * ra;
    a.pos.y -= ny * pen * ra;
    b.pos.x += nx * pen * rb;
    b.pos.y += ny * pen * rb;

    final rvx = b.vel.x - a.vel.x;
    final rvy = b.vel.y - a.vel.y;
    final vn = rvx * nx + rvy * ny;
    if (vn >= -0.001) return;

    final invA = 1 / a.mass;
    final invB = 1 / b.mass;
    final j = -(1 + 0.10) * vn / (invA + invB);
    a.vel.x -= nx * j * invA;
    a.vel.y -= ny * j * invA;
    b.vel.x += nx * j * invB;
    b.vel.y += ny * j * invB;

    // 切向摩擦
    final tx = -ny, ty = nx;
    final vt = rvx * tx + rvy * ty;
    var jt = -vt / (invA + invB);
    final maxJt = 0.5 * j;
    jt = jt.clamp(-maxJt, maxJt);
    a.vel.x -= tx * jt * invA;
    a.vel.y -= ty * jt * invA;
    b.vel.x += tx * jt * invB;
    b.vel.y += ty * jt * invB;

    final dmg = j * 0.045;
    if (-vn > 150 && dmg > 1.5) {
      final point = V2(
        (math.max(a.left, b.left) + math.min(a.right, b.right)) / 2,
        (math.max(a.top, b.top) + math.min(a.bottom, b.bottom)) / 2,
      );
      damageBox(a, dmg, point);
      damageBox(b, dmg, point);
    }
  }

  // ---------------------------------------------------------------- 圆-方块
  void _resolveCB() {
    for (final c in circles) {
      if (!c.alive) continue;
      for (final b in boxes) {
        if (!b.alive) continue;
        _collideCircleBox(c, b);
      }
    }
  }

  void _collideCircleBox(CircleBody c, BoxBody b) {
    final cx = c.pos.x.clamp(b.left, b.right);
    final cy = c.pos.y.clamp(b.top, b.bottom);
    final dx = c.pos.x - cx;
    final dy = c.pos.y - cy;
    final d2 = dx * dx + dy * dy;

    double nx, ny, pen;
    if (d2 > 1e-9) {
      final d = math.sqrt(d2);
      if (d >= c.radius) return;
      nx = dx / d;
      ny = dy / d;
      pen = c.radius - d;
    } else {
      // 圆心在方块内部
      final left = c.pos.x - b.left + c.radius;
      final right = b.right - c.pos.x + c.radius;
      final up = c.pos.y - b.top + c.radius;
      final down = b.bottom - c.pos.y + c.radius;
      final m = math.min(math.min(left, right), math.min(up, down));
      if (m == left) {
        nx = -1;
        ny = 0;
        pen = left;
      } else if (m == right) {
        nx = 1;
        ny = 0;
        pen = right;
      } else if (m == up) {
        nx = 0;
        ny = -1;
        pen = up;
      } else {
        nx = 0;
        ny = 1;
        pen = down;
      }
    }

    // 分离（圆与方块按质量比）
    final invC = 1 / c.mass;
    final invB = 1 / b.mass;
    final tot = invC + invB;
    c.pos.x += nx * pen * (invC / tot);
    c.pos.y += ny * pen * (invC / tot);
    b.pos.x -= nx * pen * (invB / tot);
    b.pos.y -= ny * pen * (invB / tot);

    final rvx = c.vel.x - b.vel.x;
    final rvy = c.vel.y - b.vel.y;
    final vn = rvx * nx + rvy * ny;
    if (vn >= -0.001) return;

    const e = 0.15;
    final j = -(1 + e) * vn / tot;
    c.vel.x += nx * j * invC;
    c.vel.y += ny * j * invC;
    b.vel.x -= nx * j * invB;
    b.vel.y -= ny * j * invB;

    final tx = -ny, ty = nx;
    final vt = rvx * tx + rvy * ty;
    var jt = -vt / tot;
    final maxJt = 0.45 * j;
    jt = jt.clamp(-maxJt, maxJt);
    c.vel.x += tx * jt * invC;
    c.vel.y += ty * jt * invC;
    b.vel.x -= tx * jt * invB;
    b.vel.y -= ty * jt * invB;

    final point = V2(cx, cy);
    final dmg = j * 0.045;
    if (-vn > 140 && dmg > 1.5) {
      if (c.kind == CircleKind.pig) {
        damageCircle(c, dmg, point);
      }
      damageBox(b, dmg, point);
    }
  }

  // ---------------------------------------------------------------- 圆-圆
  void _resolveCC() {
    final n = circles.length;
    for (int i = 0; i < n; i++) {
      final a = circles[i];
      if (!a.alive) continue;
      for (int j = i + 1; j < n; j++) {
        final b = circles[j];
        if (!b.alive) continue;
        _collideCircleCircle(a, b);
      }
    }
  }

  void _collideCircleCircle(CircleBody a, CircleBody b) {
    final dx = b.pos.x - a.pos.x;
    final dy = b.pos.y - a.pos.y;
    final d2 = dx * dx + dy * dy;
    final rr = a.radius + b.radius;
    if (d2 >= rr * rr) return;
    final d = math.sqrt(d2);
    double nx, ny;
    if (d > 1e-6) {
      nx = dx / d;
      ny = dy / d;
    } else {
      nx = 0;
      ny = 1;
    }
    final pen = rr - d;
    final invA = 1 / a.mass;
    final invB = 1 / b.mass;
    final tot = invA + invB;
    a.pos.x -= nx * pen * (invA / tot);
    a.pos.y -= ny * pen * (invA / tot);
    b.pos.x += nx * pen * (invB / tot);
    b.pos.y += ny * pen * (invB / tot);

    final rvx = b.vel.x - a.vel.x;
    final rvy = b.vel.y - a.vel.y;
    final vn = rvx * nx + rvy * ny;
    if (vn >= -0.001) return;

    const e = 0.2;
    final j = -(1 + e) * vn / tot;
    a.vel.x -= nx * j * invA;
    a.vel.y -= ny * j * invA;
    b.vel.x += nx * j * invB;
    b.vel.y += ny * j * invB;

    final tx = -ny, ty = nx;
    final vt = rvx * tx + rvy * ty;
    var jt = -vt / tot;
    final maxJt = 0.4 * j;
    jt = jt.clamp(-maxJt, maxJt);
    a.vel.x -= tx * jt * invA;
    a.vel.y -= ty * jt * invA;
    b.vel.x += tx * jt * invB;
    b.vel.y += ty * jt * invB;

    final dmg = j * 0.045;
    if (-vn > 140 && dmg > 1.5) {
      final p = V2(a.pos.x + nx * a.radius, a.pos.y + ny * a.radius);
      if (a.kind == CircleKind.pig) damageCircle(a, dmg, p);
      if (b.kind == CircleKind.pig) damageCircle(b, dmg, p);
    }
  }

  // ---------------------------------------------------------------- 伤害
  void damageBox(BoxBody b, double dmg, V2 point) {
    if (!b.alive) return;
    b.hp -= dmg;
    b.hitFlash = 1;
    events.add(ImpactEvent(b, dmg, point));
    if (b.hp <= 0) {
      b.alive = false;
    }
  }

  void damageCircle(CircleBody c, double dmg, V2 point) {
    if (!c.alive) return;
    if (c.kind != CircleKind.pig) return;
    c.hp -= dmg;
    c.hitFlash = 1;
    events.add(ImpactEvent(c, dmg, point));
    if (c.hp <= 0) {
      c.alive = false;
    }
  }
}
