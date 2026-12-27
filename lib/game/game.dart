import 'dart:math' as math;
import 'dart:ui';

import 'entities.dart';
import 'levels.dart';
import 'physics.dart';
import 'progress.dart';
import 'vec.dart';

enum GamePhase { aiming, flying, settling, won, lost }

/// 弹弓最大拉距与发射力度系数。
const double kMaxPull = 132;
const double kLaunchPower = 13.0;

/// 松手判定阈值：拉距低于它视为取消；同时也是轨迹提示出现的门槛。
const double kMinLaunchPull = 22;

/// 预测轨迹点的固定间距（逻辑像素）。
const double kTrajGap = 30;

/// 游戏内音效标识（由 Game 记录，界面层负责播放）。
enum SfxId {
  slingshotLaunch,
  birdFly,
  impactWood,
  impactStone,
  impactIce,
  breakWood,
  breakStone,
  breakIce,
  pigHit,
  pigPop,
  explosion,
  score,
  levelClear,
  levelFail,
}

/// 一条待播放的音效：gain 为相对音量系数（0~1.5），rate 为变调系数。
class SfxCue {
  final SfxId id;
  final double gain;
  final double rate;
  const SfxCue(this.id, {this.gain = 1.0, this.rate = 1.0});
}

double birdRadiusOf(BirdType t) => switch (t) {
  BirdType.red => 22.0,
  BirdType.yellow => 20.0,
  BirdType.black => 24.0,
};

/// 一局游戏的全部状态与规则。
class Game {
  int levelIndex;
  late LevelDef level;
  final Physics phys = Physics();

  GamePhase phase = GamePhase.aiming;
  int score = 0;
  int birdCursor = 0; // 下一只待发射的小鸟下标
  CircleBody? flyingBird;
  bool dragging = false;

  /// 上一帧轨迹是否一路飞出画面（此时末点不是落点，不画准星）。
  bool trajExit = false;
  V2 dragPos = V2(kAnchorX, kAnchorY);

  /// 当前屏幕可见区域在逻辑坐标里的左右边界（由 GameViewport 每帧写入）。
  /// 宽屏手机上比 [kWorldW] 更宽，轨迹和出界判定都跟着走。
  double viewLeft = 0;
  double viewRight = kWorldW;
  double time = 0;
  double shake = 0;

  int stars = 0;
  int bonus = 0;

  double winTimer = 0;
  double settleTimer = 0;
  double turnDelay = 0;

  final List<Particle> particles = [];

  /// 本帧产生的音效事件，界面层每帧读取后清空。
  final List<SfxCue> sfxCues = [];
  final List<FloatText> texts = [];
  final List<V2> trail = [];

  Game(this.levelIndex) {
    load(levelIndex);
  }

  // ---------------------------------------------------------------- 生命周期

  void load(int index) {
    levelIndex = index;
    level = kLevels[index];
    phys.clear();
    for (final b in level.blocks) {
      phys.addBox(BoxBody(V2(b.x, b.y), b.w, b.h, b.mat));
    }
    for (final p in level.pigs) {
      phys.addCircle(CircleBody.pig(V2(p.x, p.y), p.r));
    }
    phase = GamePhase.aiming;
    score = 0;
    birdCursor = 0;
    flyingBird = null;
    dragging = false;
    dragPos = V2(kAnchorX, kAnchorY);
    stars = 0;
    bonus = 0;
    winTimer = 0;
    settleTimer = 0;
    turnDelay = 0;
    shake = 0;
    particles.clear();
    texts.clear();
    trail.clear();
    sfxCues.clear();
  }

  void restart() => load(levelIndex);

  // ---------------------------------------------------------------- 只读信息

  int get birdsTotal => level.birds.length;
  int get birdsLeft => birdsTotal - birdCursor;

  BirdType? get currentBirdType =>
      phase == GamePhase.aiming && birdCursor < level.birds.length
      ? level.birds[birdCursor]
      : null;

  bool get isOver => phase == GamePhase.won || phase == GamePhase.lost;

  /// 弹弓上的小鸟当前位置（待发射时微微浮动）。
  V2 get slingBirdPos {
    if (dragging) return dragPos;
    final bob = math.sin(time * 2.4) * 3.0;
    return V2(kAnchorX, kAnchorY + bob);
  }

  /// 当前拉弓向量（从拖拽点到锚点）。
  V2 get pull => V2(kAnchorX - dragPos.x, kAnchorY - dragPos.y);

  double get pullRatio => (pull.length / kMaxPull).clamp(0.0, 1.0);

  /// 预测轨迹采样点：按固定间距取样，保证点距均匀、数量稳定。
  ///
  /// 物理积分用很小的步长（1/125 s），但只记录与上一个点间距 >= kTrajGap 的
  /// 位置，这样无论拉弓力度大小，画出来的点都是均匀的一串，不会出现「一拉满
  /// 就只剩三四个点」。与发射判定同阈值（kMinLaunchPull），提示出现即代表松手
  /// 会发射。
  List<V2> previewTrajectory() {
    trajExit = false;
    if (!dragging) return const [];
    final vel0 = pull * kLaunchPower;
    if (vel0.length < kMinLaunchPull * kLaunchPower) return const [];
    var px = dragPos.x;
    var py = dragPos.y;
    var vx = vel0.x;
    var vy = vel0.y;
    final pts = <V2>[];
    const step = 0.008;
    final r = birdRadiusOf(currentBirdType ?? BirdType.red);
    V2? stop;
    // 上限放宽到「足够飞完整屏」，不再在途中截断。
    for (int i = 0; i < 3000; i++) {
      vy += kGravity * step;
      px += vx * step;
      py += vy * step;
      // 第一个碰撞点（方块 / 猪 / 地面）就是准星落点。
      if (_hitsScene(px, py, r)) {
        stop = V2(px, py);
        break;
      }
      if (py >= kGroundTop - r) {
        stop = V2(px, kGroundTop - r);
        break;
      }
      if (px >= viewRight - r || px < viewLeft + 40) {
        // 飞出画面：末点只是「出界处」，不是落点。
        trajExit = true;
        stop = V2(px.clamp(viewLeft + 40, viewRight - r), py);
        break;
      }
      if (pts.isEmpty || (V2(px, py) - pts.last).length >= kTrajGap) {
        pts.add(V2(px, py));
      }
    }
    if (stop != null) {
      if (pts.isEmpty || (stop - pts.last).length >= kTrajGap * 0.4) {
        pts.add(stop);
      } else {
        pts[pts.length - 1] = stop;
      }
    }
    return pts;
  }

  /// 预测用：半径 r 的圆是否已经压到还没被打掉的方块或猪。
  bool _hitsScene(double x, double y, double r) {
    for (final b in phys.boxes) {
      if (!b.alive) continue;
      final cx = x.clamp(b.left, b.right).toDouble();
      final cy = y.clamp(b.top, b.bottom).toDouble();
      final dx = x - cx, dy = y - cy;
      if (dx * dx + dy * dy <= r * r) return true;
    }
    for (final c in phys.circles) {
      if (!c.alive || c.kind != CircleKind.pig) continue;
      final dx = x - c.pos.x, dy = y - c.pos.y;
      final rr = r + c.radius;
      if (dx * dx + dy * dy <= rr * rr) return true;
    }
    return false;
  }

  // ---------------------------------------------------------------- 输入

  void pointerDown(V2 p) {
    if (phase == GamePhase.aiming) {
      final onBird = (p - slingBirdPos).length < 120;
      final onAnchor = (p - V2(kAnchorX, kAnchorY)).length < 160;
      if (onBird || onAnchor || p.x < kAnchorX + 120) {
        dragging = true;
        dragPos = _clampPull(p);
      }
    } else if (phase == GamePhase.flying) {
      triggerAbility();
    }
  }

  void pointerMove(V2 p) {
    if (dragging) dragPos = _clampPull(p);
  }

  void pointerUp() {
    if (!dragging) return;
    dragging = false;
    final p = pull;
    if (p.length < kMinLaunchPull) {
      dragPos = V2(kAnchorX, kAnchorY);
      return;
    }
    _launch(p);
  }

  V2 _clampPull(V2 p) {
    final dx = p.x - kAnchorX;
    final dy = p.y - kAnchorY;
    final d = math.sqrt(dx * dx + dy * dy);
    if (d <= kMaxPull) return V2(p.x, p.y);
    final k = kMaxPull / d;
    return V2(kAnchorX + dx * k, kAnchorY + dy * k);
  }

  void _launch(V2 pullVector) {
    final type = level.birds[birdCursor];
    final r = birdRadiusOf(type);
    final start = V2(dragPos.x, dragPos.y);
    final b = CircleBody.bird(type, start, pullVector * kLaunchPower, r);
    b.age = 0;
    phys.addCircle(b);
    flyingBird = b;
    birdCursor++;
    phase = GamePhase.flying;
    trail.clear();
    dragPos = V2(kAnchorX, kAnchorY);
    final power = (pullVector.length / kMaxPull).clamp(0.0, 1.0).toDouble();
    sfxCues.add(
      SfxCue(
        SfxId.slingshotLaunch,
        gain: 0.6 + 0.4 * power,
        rate: 0.86 + 0.26 * power,
      ),
    );
    sfxCues.add(SfxCue(SfxId.birdFly, gain: 0.55 + 0.4 * power));
  }

  /// 飞行中点击触发技能：黄鸟加速、黑鸟爆炸。
  void triggerAbility() {
    final b = flyingBird;
    if (b == null || phase != GamePhase.flying || b.usedAbility) return;
    switch (b.birdType) {
      case BirdType.red:
        break;
      case BirdType.yellow:
        b.usedAbility = true;
        var v = b.vel * 1.9;
        if (v.length > 2600) {
          v = v * (2600 / v.length);
        }
        b.vel.set(v);
        sfxCues.add(const SfxCue(SfxId.slingshotLaunch, gain: 0.5, rate: 1.55));
        sfxCues.add(const SfxCue(SfxId.birdFly, gain: 0.7, rate: 1.4));
        for (int i = 0; i < 10; i++) {
          particles.add(
            Particle(
              V2(b.pos.x, b.pos.y),
              V2(
                -b.vel.x * 0.12 + _rnd(-90, 90),
                -b.vel.y * 0.12 + _rnd(-90, 90),
              ),
              _rnd(5, 10),
              const Color(0xFFFFE45C),
              _rnd(0.25, 0.5),
              _rnd(0, 6.28),
              _rnd(-8, 8),
            ),
          );
        }
        break;
      case BirdType.black:
        b.usedAbility = true;
        _explode(V2(b.pos.x, b.pos.y), 175);
        _removeFlyingBird();
        break;
    }
  }

  // ---------------------------------------------------------------- 更新

  void update(double dt) {
    if (dt <= 0) return;
    final d = dt > 1 / 20 ? 1 / 20 : dt;
    time += d;
    shake = math.max(0.0, shake - d * 3.4);

    _updateEffects(d);

    if (phase == GamePhase.won || phase == GamePhase.lost) {
      phys.step(d);
      _handleDeaths();
      return;
    }

    phys.step(d);
    _handleDeaths();
    _collectImpactEffects();

    final bird = flyingBird;
    if (bird != null) {
      trail.add(V2(bird.pos.x, bird.pos.y));
      if (trail.length > 30) trail.removeAt(0);

      final slow = bird.vel.length < 45;
      final out =
          bird.pos.x > viewRight + 140 ||
          bird.pos.x < viewLeft - 140 ||
          bird.pos.y > kWorldH + 160;
      if ((bird.age > 0.55 && slow) || bird.age > 8 || out) {
        _retireBird();
      }
    }

    final pigsLeft = phys.circles.any((c) => c.kind == CircleKind.pig);
    if (!pigsLeft) {
      winTimer += d;
      if (winTimer > 0.8) _win();
      return;
    }
    winTimer = 0;

    if (flyingBird == null) {
      if (birdCursor >= level.birds.length) {
        final calm = _worldCalm();
        settleTimer = calm ? settleTimer + d : 0;
        if (settleTimer > 1.1) _lose();
      } else if (turnDelay > 0) {
        turnDelay -= d;
        if (turnDelay <= 0) {
          turnDelay = 0;
          phase = GamePhase.aiming;
          dragPos = V2(kAnchorX, kAnchorY);
        }
      }
    }
  }

  bool _worldCalm() {
    for (final b in phys.boxes) {
      if (b.vel.length > 26) return false;
    }
    for (final c in phys.circles) {
      if (c.vel.length > 26) return false;
    }
    return true;
  }

  void _retireBird() {
    _removeFlyingBird();
    phase = GamePhase.settling;
    turnDelay = 0.4;
  }

  void _removeFlyingBird() {
    final b = flyingBird;
    if (b == null) return;
    flyingBird = null;
    phys.circles.remove(b);
    for (int i = 0; i < 5; i++) {
      particles.add(
        Particle(
          V2(b.pos.x, b.pos.y),
          V2(_rnd(-70, 70), _rnd(-90, 20)),
          _rnd(4, 8),
          const Color(0xFFFFFFFF),
          _rnd(0.2, 0.45),
          _rnd(0, 6.28),
          _rnd(-6, 6),
        ),
      );
    }
  }

  void _win() {
    if (phase == GamePhase.won) return;
    phase = GamePhase.won;
    final remaining = level.birds.length - birdCursor;
    bonus = remaining * 10000;
    score += bonus;
    stars = remaining >= 2 ? 3 : (remaining == 1 ? 2 : 1);
    GameProgress.record(levelIndex, stars, score);
    sfxCues.add(const SfxCue(SfxId.levelClear));
  }

  void _lose() {
    if (phase == GamePhase.lost) return;
    phase = GamePhase.lost;
    GameProgress.record(levelIndex, 0, score);
    sfxCues.add(const SfxCue(SfxId.levelFail));
  }

  // ---------------------------------------------------------------- 爆炸

  void _explode(V2 center, double radius) {
    shake = 1.0;
    sfxCues.add(const SfxCue(SfxId.explosion));
    for (int i = 0; i < 34; i++) {
      final a = _rnd(0, 6.2832);
      final sp = _rnd(120, 760);
      final col = i % 3 == 0
          ? const Color(0xFFFF8A3D)
          : (i % 3 == 1 ? const Color(0xFFFFD24A) : const Color(0xFF4A4A52));
      particles.add(
        Particle(
          V2(
            center.x + math.cos(a) * _rnd(0, 30),
            center.y + math.sin(a) * _rnd(0, 30),
          ),
          V2(math.cos(a) * sp, math.sin(a) * sp),
          _rnd(6, 18),
          col,
          _rnd(0.35, 0.8),
          a,
          _rnd(-10, 10),
        ),
      );
    }

    for (final b in phys.boxes) {
      if (!b.alive) continue;
      final dx = b.pos.x - center.x;
      final dy = b.pos.y - center.y;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d > radius) continue;
      final falloff = 1 - d / radius;
      final dir = d < 0.01 ? V2(0, -1) : V2(dx / d, dy / d);
      final dv = 1150 * falloff / math.sqrt(b.mass);
      b.vel.addScaled(dir, dv);
      phys.damageBox(b, 170 * falloff, b.pos);
    }

    for (final c in phys.circles) {
      final dx = c.pos.x - center.x;
      final dy = c.pos.y - center.y;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d > radius + c.radius) continue;
      final falloff = (1 - d / (radius + c.radius)).clamp(0.0, 1.0);
      final dir = d < 0.01 ? V2(0, -1) : V2(dx / d, dy / d);
      c.vel.addScaled(dir, 1000 * falloff / math.sqrt(c.mass));
      if (c.kind == CircleKind.pig) {
        phys.damageCircle(c, 95 * falloff, c.pos);
      }
    }
  }

  // ---------------------------------------------------------------- 死亡与特效

  void _handleDeaths() {
    if (phys.boxes.any((b) => !b.alive)) {
      final dead = phys.boxes.where((b) => !b.alive).toList();
      for (final b in dead) {
        _spawnDebris(b);
        score += b.mat.points;
        texts.add(
          FloatText(
            '+${b.mat.points}',
            V2(b.pos.x, b.pos.y - 8),
            const Color(0xFFFFC83D),
          ),
        );
        final id = switch (b.mat) {
          BlockMaterial.wood => SfxId.breakWood,
          BlockMaterial.stone => SfxId.breakStone,
          BlockMaterial.ice => SfxId.breakIce,
        };
        final size = (b.w * b.h / 4000).clamp(0.0, 1.0).toDouble();
        sfxCues.add(SfxCue(id, gain: 0.75 + 0.25 * size, rate: _rnd(0.9, 1.1)));
      }
      sfxCues.add(const SfxCue(SfxId.score, gain: 0.9));
      phys.boxes.removeWhere((b) => !b.alive);
    }

    if (phys.circles.any((c) => !c.alive)) {
      final dead = phys.circles.where((c) => !c.alive).toList();
      for (final c in dead) {
        if (c.kind == CircleKind.pig) {
          _spawnPigPoof(c);
          score += 5000;
          texts.add(
            FloatText(
              '+5000',
              V2(c.pos.x, c.pos.y - 22),
              const Color(0xFF9CFF5A),
            ),
          );
          shake = math.min(1.0, shake + 0.3);
          sfxCues.add(SfxCue(SfxId.pigPop, gain: 0.9, rate: _rnd(0.92, 1.08)));
          sfxCues.add(const SfxCue(SfxId.score, gain: 0.8));
        }
      }
      phys.circles.removeWhere((c) => !c.alive);
    }
  }

  void _collectImpactEffects() {
    var added = 0;
    for (final e in phys.events) {
      if (e.damage > 40) {
        shake = math.min(0.7, shake + e.damage / 900);
      }
      if (e.damage > 9) {
        final body = e.body;
        final strength = (e.damage / 70).clamp(0.0, 1.0).toDouble();
        if (body is BoxBody) {
          final id = switch (body.mat) {
            BlockMaterial.wood => SfxId.impactWood,
            BlockMaterial.stone => SfxId.impactStone,
            BlockMaterial.ice => SfxId.impactIce,
          };
          sfxCues.add(
            SfxCue(id, gain: 0.35 + 0.65 * strength, rate: _rnd(0.9, 1.12)),
          );
        } else if (body is CircleBody && body.kind == CircleKind.pig) {
          sfxCues.add(
            SfxCue(
              SfxId.pigHit,
              gain: 0.4 + 0.6 * strength,
              rate: _rnd(0.95, 1.1),
            ),
          );
        }
      }
      if (e.damage > 9 && particles.length + added < 420) {
        final n = e.damage > 30 ? 3 : 1;
        for (int i = 0; i < n; i++) {
          particles.add(
            Particle(
              V2(e.point.x + _rnd(-8, 8), e.point.y + _rnd(-8, 8)),
              V2(_rnd(-120, 120), _rnd(-200, -20)),
              _rnd(3, 7),
              const Color(0xFFEEDDBB),
              _rnd(0.2, 0.45),
              _rnd(0, 6.28),
              _rnd(-6, 6),
            ),
          );
          added++;
        }
      }
    }
  }

  void _spawnDebris(BoxBody b) {
    final n = (6 + b.w * b.h / 300).clamp(6, 18).toInt();
    final col = b.mat.baseColor;
    final dark = b.mat.darkColor;
    for (int i = 0; i < n; i++) {
      particles.add(
        Particle(
          V2(
            b.pos.x + _rnd(-b.w / 2, b.w / 2),
            b.pos.y + _rnd(-b.h / 2, b.h / 2),
          ),
          V2(_rnd(-230, 230), _rnd(-330, -40)),
          _rnd(5, 16),
          i.isEven ? col : dark,
          _rnd(0.5, 1.1),
          _rnd(0, 6.28),
          _rnd(-9, 9),
        ),
      );
    }
  }

  void _spawnPigPoof(CircleBody c) {
    for (int i = 0; i < 16; i++) {
      final a = _rnd(0, 6.2832);
      final sp = _rnd(60, 340);
      particles.add(
        Particle(
          V2(c.pos.x, c.pos.y),
          V2(math.cos(a) * sp, math.sin(a) * sp - 120),
          _rnd(5, 14),
          i % 3 == 0 ? const Color(0xFFE9FFE0) : const Color(0xFF7BC043),
          _rnd(0.35, 0.8),
          a,
          _rnd(-9, 9),
        ),
      );
    }
  }

  void _updateEffects(double d) {
    for (final p in particles) {
      p.vel.y += 1300 * d;
      p.pos.x += p.vel.x * d;
      p.pos.y += p.vel.y * d;
      p.rot += p.spin * d;
      p.life -= d;
    }
    particles.removeWhere((p) => p.life <= 0 || p.pos.y > kWorldH + 80);

    for (final t in texts) {
      t.pos.y -= 55 * d;
      t.life -= d;
    }
    texts.removeWhere((t) => t.life <= 0);
  }

  static final math.Random _rng = math.Random();
  double _rnd(double a, double b) => a + _rng.nextDouble() * (b - a);
}
