import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'entities.dart';
import 'game.dart';
import 'levels.dart';
import 'vec.dart';
import 'viewport.dart';

/// 把游戏世界（1600x900 逻辑坐标）按自适应视口画到画布上。
class GamePainter extends CustomPainter {
  final Game g;
  final GameViewport view;
  GamePainter(this.g, [GameViewport? view])
    : view = view ?? GameViewport.fit(const Size(kWorldW, kWorldH));

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    // 视口：把可见逻辑区域映射到整个画布（宽高比不一致时多出的空间由背景填满）
    canvas.translate(-view.left * view.scale, -view.top * view.scale);
    canvas.scale(view.scale);

    if (g.shake > 0.001) {
      final s = g.shake * 10;
      canvas.translate(math.sin(g.time * 87) * s, math.cos(g.time * 103) * s);
    }

    _drawSky(canvas);
    _drawHills(canvas);
    _drawGround(canvas);
    _drawWaitingBirds(canvas);
    _drawSlingBack(canvas);
    _drawBlocks(canvas);
    _drawPigs(canvas);
    _drawTrail(canvas);
    _drawFlyingBird(canvas);
    _drawSlingBird(canvas);
    _drawSlingFront(canvas);
    _drawTrajectory(canvas);
    _drawParticles(canvas);
    _drawTexts(canvas);

    canvas.restore();
  }

  // ---------------------------------------------------------------- 背景

  void _drawSky(Canvas canvas) {
    final rect = Rect.fromLTRB(
      view.left,
      math.min(view.top, 0),
      view.right,
      math.max(view.bottom, kWorldH),
    );
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF6EC6F2), Color(0xFFA9E1FA), Color(0xFFE3F6FF)],
        stops: [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, paint);

    // 太阳（始终靠近画面右侧）
    final sun = Offset(view.right - 230, 140);
    canvas.drawCircle(sun, 130, Paint()..color = const Color(0x33FFF4B8));
    canvas.drawCircle(sun, 88, Paint()..color = const Color(0x55FFF4B8));
    canvas.drawCircle(sun, 56, Paint()..color = const Color(0xFFFFF6C9));

    // 云
    final drift = g.time * 10;
    final span = view.right - view.left + 200;
    final x0 = view.left - 100;
    final top = math.min(view.top, 0.0);
    _cloud(canvas, x0 + ((180 + drift) % span), top + 150, 1.0);
    _cloud(canvas, x0 + ((700 + drift * 0.7) % span), top + 90, 1.25);
    _cloud(canvas, x0 + ((1180 + drift * 0.5) % span), top + 220, 0.85);
    _cloud(canvas, x0 + ((460 + drift * 0.85) % span), top + 290, 0.7);
  }

  void _cloud(Canvas canvas, double x, double y, double s) {
    final p = Paint()..color = const Color(0xE6FFFFFF);
    canvas.drawCircle(Offset(x, y), 34 * s, p);
    canvas.drawCircle(Offset(x + 40 * s, y + 8 * s), 26 * s, p);
    canvas.drawCircle(Offset(x - 42 * s, y + 10 * s), 24 * s, p);
    canvas.drawCircle(Offset(x + 10 * s, y - 18 * s), 26 * s, p);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 62 * s, y + 4 * s, 128 * s, 26 * s),
        Radius.circular(13 * s),
      ),
      p,
    );
  }

  void _drawHills(Canvas canvas) {
    final far = Path()
      ..moveTo(-60, kGroundTop + 10)
      ..quadraticBezierTo(180, 560, 470, kGroundTop + 10)
      ..quadraticBezierTo(760, 500, 1080, kGroundTop + 10)
      ..quadraticBezierTo(1350, 590, 1680, kGroundTop + 10)
      ..close();

    final near = Path()
      ..moveTo(-60, kGroundTop + 10)
      ..quadraticBezierTo(220, 680, 560, kGroundTop + 10)
      ..quadraticBezierTo(880, 655, 1210, kGroundTop + 10)
      ..quadraticBezierTo(1450, 690, 1680, kGroundTop + 10)
      ..close();
    // 山丘按 1600 宽平铺，填满视口（宽屏时左右多出的部分也有远景）
    final farPaint = Paint()..color = const Color(0xFF9AD98E);
    final nearPaint = Paint()..color = const Color(0xFF7CC46A);
    final first = ((view.left) / 1600).floor() * 1600 - 1600;
    for (double dx = first.toDouble(); dx < view.right + 100; dx += 1600) {
      canvas.save();
      canvas.translate(dx, 0);
      canvas.drawPath(far, farPaint);
      canvas.drawPath(near, nearPaint);
      canvas.restore();
    }
  }

  void _drawGround(Canvas canvas) {
    final l = view.left;
    final r = view.right;
    final w = r - l;
    final bottom = math.max(view.bottom, kWorldH);
    final dirt = Rect.fromLTWH(l, kGroundTop, w, bottom - kGroundTop);
    canvas.drawRect(
      dirt,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB07A42), Color(0xFF7A4B20)],
        ).createShader(dirt),
    );

    // 草皮
    canvas.drawRect(
      Rect.fromLTWH(l, kGroundTop, w, 24),
      Paint()..color = const Color(0xFF5FBF4B),
    );
    canvas.drawRect(
      Rect.fromLTWH(l, kGroundTop + 20, w, 6),
      Paint()..color = const Color(0xFF3E9B33),
    );

    // 草丛
    final tuft = Paint()..color = const Color(0xFF4FB03F);
    final tuftCount = (w / 74).ceil() + 1;
    for (int i = 0; i < tuftCount; i++) {
      final x = l + 30.0 + i * 74 + (i.isEven ? 0 : 12);
      canvas.drawPath(
        Path()
          ..moveTo(x, kGroundTop + 2)
          ..lineTo(x + 4, kGroundTop - 12)
          ..lineTo(x + 9, kGroundTop + 2)
          ..close(),
        tuft,
      );
    }

    // 泥土斑点
    final speck = Paint()..color = const Color(0x33000000);
    final speckCount = (w / 40).ceil() + 4;
    for (int i = 0; i < speckCount; i++) {
      final x = l + _hash(i, 1) * w;
      final y =
          kGroundTop +
          40 +
          _hash(i, 2) * math.max(20.0, bottom - kGroundTop - 50);
      canvas.drawCircle(Offset(x, y), 2 + _hash(i, 3) * 3, speck);
    }
  }

  // ---------------------------------------------------------------- 弹弓

  V2 get _leftTip => V2(kAnchorX - 22, kAnchorY - 4);
  V2 get _rightTip => V2(kAnchorX + 22, kAnchorY - 4);

  void _drawSlingBack(Canvas canvas) {
    final wood = Paint()
      ..color = const Color(0xFF7A4A1F)
      ..strokeWidth = 15
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final woodDark = Paint()
      ..color = const Color(0xFF5B3513)
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // 主干
    canvas.drawLine(
      const Offset(kAnchorX, kGroundTop),
      const Offset(kAnchorX, kAnchorY + 86),
      woodDark,
    );
    canvas.drawLine(
      const Offset(kAnchorX, kGroundTop),
      const Offset(kAnchorX, kAnchorY + 86),
      wood,
    );
    // 左叉
    canvas.drawLine(
      const Offset(kAnchorX, kAnchorY + 86),
      Offset(_leftTip.x, _leftTip.y),
      wood,
    );
    // 右叉（先画，后画小鸟会盖住）
    canvas.drawLine(
      const Offset(kAnchorX, kAnchorY + 86),
      Offset(_rightTip.x, _rightTip.y),
      wood,
    );

    // 后皮筋
    if (g.currentBirdType != null) {
      final p = g.slingBirdPos;
      canvas.drawLine(
        Offset(_leftTip.x, _leftTip.y),
        Offset(p.x, p.y + 2),
        Paint()
          ..color = const Color(0xFF3E2412)
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _drawSlingFront(Canvas canvas) {
    if (g.currentBirdType == null) return;
    final p = g.slingBirdPos;
    // 前皮筋 + 皮兜
    canvas.drawLine(
      Offset(_rightTip.x, _rightTip.y),
      Offset(p.x, p.y + 2),
      Paint()
        ..color = const Color(0xFF3E2412)
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round,
    );
    if (g.dragging) {
      final dir = V2(p.x - kAnchorX, p.y - kAnchorY);
      final len = dir.length;
      if (len > 0.01) {
        final nx = -dir.y / len;
        final ny = dir.x / len;
        canvas.drawLine(
          Offset(p.x - nx * 16, p.y - ny * 16),
          Offset(p.x + nx * 16, p.y + ny * 16),
          Paint()
            ..color = const Color(0xFF4A2A14)
            ..strokeWidth = 10
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  // ---------------------------------------------------------------- 小鸟

  void _drawWaitingBirds(Canvas canvas) {
    final startIdx = g.phase == GamePhase.aiming
        ? g.birdCursor + 1
        : g.birdCursor;
    for (int i = startIdx; i < g.level.birds.length; i++) {
      final k = i - startIdx;
      final x = kAnchorX - 78 - k * 48.0;
      final y = kGroundTop - 15;
      paintBird(canvas, V2(x, y), 16, g.level.birds[i], time: g.time, id: i);
    }
  }

  void _drawFlyingBird(Canvas canvas) {
    final b = g.flyingBird;
    if (b == null) return;
    final ready = !b.usedAbility && b.birdType != BirdType.red;
    paintBird(
      canvas,
      b.pos,
      b.radius,
      b.birdType,
      angle: b.angle,
      glow: ready,
      time: g.time,
      id: 99,
    );
  }

  void _drawSlingBird(Canvas canvas) {
    final t = g.currentBirdType;
    if (t == null) return;
    paintBird(canvas, g.slingBirdPos, birdRadiusOf(t), t, time: g.time, id: 7);
  }

  void _drawTrail(Canvas canvas) {
    final n = g.trail.length;
    for (int i = 0; i < n; i++) {
      final p = g.trail[i];
      final k = i / n;
      canvas.drawCircle(
        Offset(p.x, p.y),
        3 + k * 5,
        Paint()..color = Color.fromRGBO(255, 255, 255, 0.10 + 0.35 * k),
      );
    }
  }

  // ---------------------------------------------------------------- 方块与猪

  void _drawBlocks(Canvas canvas) {
    for (final b in g.phys.boxes) {
      if (!b.alive) continue;
      _drawBox(canvas, b);
    }
  }

  void _drawBox(Canvas canvas, BoxBody b) {
    final rect = Rect.fromLTRB(b.left, b.top, b.right, b.bottom);
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(4));
    final base = b.mat.baseColor;
    final dark = b.mat.darkColor;
    final horizontal = b.w >= b.h;

    canvas.drawRRect(rr, Paint()..color = base);

    // 顶部高光
    canvas.drawRect(
      Rect.fromLTRB(
        b.left + 2,
        b.top + 2,
        b.right - 2,
        b.top + math.min(7, b.h * 0.22),
      ),
      Paint()..color = const Color(0x2EFFFFFF),
    );

    final line = Paint()
      ..color = Color.fromRGBO(
        (dark.r * 255).round(),
        (dark.g * 255).round(),
        (dark.b * 255).round(),
        0.55,
      )
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    if (b.mat == BlockMaterial.wood) {
      if (horizontal) {
        for (int i = 1; i <= 2; i++) {
          final y = b.top + b.h * (i / 3);
          canvas.drawLine(Offset(b.left + 5, y), Offset(b.right - 5, y), line);
        }
        final cx = b.left + b.w * (0.25 + 0.5 * _hash(b.seed, 1));
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, b.pos.y),
            width: b.w * 0.16,
            height: b.h * 0.4,
          ),
          Paint()..color = Color.fromRGBO(0x8E, 0x5A, 0x28, 0.55),
        );
      } else {
        for (int i = 1; i <= 2; i++) {
          final x = b.left + b.w * (i / 3);
          canvas.drawLine(Offset(x, b.top + 5), Offset(x, b.bottom - 5), line);
        }
        final cy = b.top + b.h * (0.25 + 0.5 * _hash(b.seed, 2));
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(b.pos.x, cy),
            width: b.w * 0.4,
            height: b.h * 0.14,
          ),
          Paint()..color = Color.fromRGBO(0x8E, 0x5A, 0x28, 0.55),
        );
      }
    } else if (b.mat == BlockMaterial.stone) {
      // 石块：斑纹
      final dot = Paint()..color = Color.fromRGBO(0x5F, 0x67, 0x71, 0.5);
      for (int i = 0; i < 4; i++) {
        final px = b.left + b.w * (0.15 + 0.7 * _hash(b.seed, i + 3));
        final py = b.top + b.h * (0.15 + 0.7 * _hash(b.seed, i + 9));
        canvas.drawCircle(Offset(px, py), math.min(b.w, b.h) * 0.05 + 1, dot);
      }
      if (horizontal) {
        canvas.drawLine(
          Offset(b.left + b.w * 0.12, b.pos.y),
          Offset(b.left + b.w * 0.55, b.pos.y),
          line,
        );
      } else {
        canvas.drawLine(
          Offset(b.pos.x, b.top + b.h * 0.18),
          Offset(b.pos.x, b.top + b.h * 0.5),
          line,
        );
      }
    } else {
      // 冰块：斜向高光
      final hl = Paint()
        ..color = const Color(0x66FFFFFF)
        ..strokeWidth = math.min(b.w, b.h) * 0.14
        ..strokeCap = StrokeCap.round;
      if (horizontal) {
        canvas.drawLine(
          Offset(b.left + b.w * 0.14, b.top + 4),
          Offset(b.left + b.w * 0.32, b.bottom - 4),
          hl,
        );
        canvas.drawLine(
          Offset(b.left + b.w * 0.52, b.top + 4),
          Offset(b.left + b.w * 0.6, b.bottom - 4),
          hl,
        );
      } else {
        canvas.drawLine(
          Offset(b.left + 4, b.top + b.h * 0.12),
          Offset(b.right - 4, b.top + b.h * 0.28),
          hl,
        );
        canvas.drawLine(
          Offset(b.left + 4, b.top + b.h * 0.5),
          Offset(b.right - 4, b.top + b.h * 0.56),
          hl,
        );
      }
    }

    // 边框
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = dark,
    );

    // 裂纹
    final dmg = 1 - (b.hp / b.maxHp).clamp(0.0, 1.0);
    if (dmg > 0.2) {
      final crack = Paint()
        ..color = const Color(0xCC2B1A0C)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      final n = (dmg * 4).ceil().clamp(1, 4);
      for (int i = 0; i < n; i++) {
        final sx = b.left + b.w * (0.15 + 0.7 * _hash(b.seed, i + 21));
        final sy = b.top + b.h * 0.1;
        final path = Path()..moveTo(sx, sy);
        double cx = sx;
        double cy = sy;
        for (int k = 0; k < 3; k++) {
          cx += (_hash(b.seed, i * 7 + k + 31) - 0.5) * b.w * 0.5;
          cy += b.h * 0.28;
          path.lineTo(
            cx.clamp(b.left + 2, b.right - 2),
            cy.clamp(b.top + 2, b.bottom - 2),
          );
        }
        canvas.drawPath(path, crack);
      }
    }

    // 受击闪白
    if (b.hitFlash > 0.01) {
      canvas.drawRRect(
        rr,
        Paint()
          ..color = Color.fromRGBO(
            255,
            255,
            255,
            0.55 * b.hitFlash.clamp(0.0, 1.0),
          ),
      );
    }
  }

  void _drawPigs(Canvas canvas) {
    for (final p in g.phys.circles) {
      if (!p.alive || p.kind != CircleKind.pig) continue;
      _drawPig(canvas, p);
    }
  }

  void _drawPig(Canvas canvas, CircleBody p) {
    final r = p.radius;
    canvas.save();
    canvas.translate(p.pos.x, p.pos.y);

    const green = Color(0xFF7BC043);
    const dark = Color(0xFF3F7A1E);
    const light = Color(0xFFB2E57A);

    // 耳朵
    canvas.drawCircle(
      Offset(-r * 0.58, -r * 0.78),
      r * 0.3,
      Paint()..color = Color(0xFF6BB038),
    );
    canvas.drawCircle(
      Offset(r * 0.58, -r * 0.78),
      r * 0.3,
      Paint()..color = Color(0xFF6BB038),
    );

    // 身体
    canvas.drawCircle(Offset.zero, r, Paint()..color = green);
    canvas.drawCircle(
      Offset(-r * 0.34, -r * 0.46),
      r * 0.3,
      Paint()..color = const Color(0x40FFFFFF),
    );

    // 鼻子
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, r * 0.2),
        width: r * 0.92,
        height: r * 0.64,
      ),
      Paint()..color = light,
    );
    final nostril = Paint()..color = dark;
    canvas.drawCircle(Offset(-r * 0.19, r * 0.2), r * 0.1, nostril);
    canvas.drawCircle(Offset(r * 0.19, r * 0.2), r * 0.1, nostril);

    // 眼睛
    final ey = -r * 0.3;
    final white = Paint()..color = const Color(0xFFFFFFFF);
    final pupil = Paint()..color = const Color(0xFF1F1F1F);
    canvas.drawCircle(Offset(-r * 0.34, ey), r * 0.22, white);
    canvas.drawCircle(Offset(r * 0.34, ey), r * 0.22, white);
    canvas.drawCircle(Offset(-r * 0.3, ey + r * 0.02), r * 0.09, pupil);
    canvas.drawCircle(Offset(r * 0.38, ey + r * 0.02), r * 0.09, pupil);

    // 眉毛：受伤后更凶
    final dmg = 1 - (p.hp / p.maxHp).clamp(0.0, 1.0);
    final brow = Paint()
      ..color = dark
      ..strokeWidth = math.max(2, r * 0.1)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(-r * 0.56, ey - r * 0.26),
      Offset(-r * 0.14, ey - r * 0.36 + dmg * r * 0.14),
      brow,
    );
    canvas.drawLine(
      Offset(r * 0.56, ey - r * 0.26),
      Offset(r * 0.14, ey - r * 0.36 + dmg * r * 0.14),
      brow,
    );

    // 轮廓
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2, r * 0.1)
        ..color = dark,
    );

    // 受击
    if (p.hitFlash > 0.01) {
      canvas.drawCircle(
        Offset.zero,
        r,
        Paint()
          ..color = Color.fromRGBO(
            255,
            255,
            255,
            0.5 * p.hitFlash.clamp(0.0, 1.0),
          ),
      );
    }

    canvas.restore();
  }

  // ---------------------------------------------------------------- 轨迹与粒子

  void _drawTrajectory(Canvas canvas) {
    if (!g.dragging) return;
    final pts = g.previewTrajectory();
    if (pts.isEmpty) return;
    final ratio = g.pullRatio;
    // 拉得越满颜色越暖，但始终保持深色描边，天空底色上也能看清。
    final core = Color.lerp(
      const Color(0xFFFFFFFF),
      const Color(0xFFFFC23D),
      ratio,
    )!;
    final n = pts.length;
    final outline = Paint()..style = PaintingStyle.fill;
    final light = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < n; i++) {
      final t = n <= 1 ? 0.0 : i / (n - 1);
      final p = pts[i];
      final pt = Offset(p.x, p.y);
      final radius = 9.6 - 4.6 * t; // 9.6 → 5
      final alpha = 1.0 - 0.10 * t; // 1.0 → 0.90
      // 描边不跟着变淡：它是浅色天空上的主要对比来源。
      outline.color = Color.fromRGBO(
        20,
        30,
        44,
        0.86 - 0.18 * t,
      ); // 0.86 → 0.68
      canvas.drawCircle(pt, radius + 2.6, outline);
      canvas.drawCircle(
        pt,
        radius,
        Paint()..color = core.withValues(alpha: alpha),
      );
      light.color = Color.fromRGBO(255, 255, 255, 0.80 * alpha);
      canvas.drawCircle(
        Offset(p.x - radius * 0.32, p.y - radius * 0.32),
        radius * 0.34,
        light,
      );
    }

    // 落点标记：跟着呼吸脉动的准星，告诉玩家「就打这儿」。
    // 飞出画面的轨迹没有落点，不画准星（否则会钉在屏幕边缘的半空里）。
    if (g.trajExit) return;
    final last = pts.last;
    final pulse = 1 + 0.10 * math.sin(g.time * 7.0);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..color = const Color(0x88121826);
    final ringIn = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..color = core.withValues(alpha: 0.95);
    final c = Offset(last.x, last.y);
    canvas.drawCircle(c, 20 * pulse, ring);
    canvas.drawCircle(c, 20 * pulse, ringIn);
    canvas.drawCircle(c, 5.0, Paint()..color = const Color(0xCC121826));
    canvas.drawCircle(c, 3.0, Paint()..color = core);
  }

  void _drawParticles(Canvas canvas) {
    for (final p in g.particles) {
      final a = (p.life / p.maxLife).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(p.pos.x, p.pos.y);
      canvas.rotate(p.rot);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size),
        Paint()
          ..color = Color.fromRGBO(
            (p.color.r * 255).round(),
            (p.color.g * 255).round(),
            (p.color.b * 255).round(),
            a * p.color.a,
          ),
      );
      canvas.restore();
    }
  }

  void _drawTexts(Canvas canvas) {
    for (final t in g.texts) {
      final a = (t.life / t.maxLife).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: t.text,
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            color: t.color.withValues(alpha: a),
            shadows: const [
              Shadow(
                color: Color(0xAA000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(t.pos.x - tp.width / 2, t.pos.y - tp.height / 2));
    }
  }

  double _hash(int seed, int k) {
    final v = math.sin((seed.abs() + k * 79) * 12.9898) * 43758.5453;
    return v - v.floorToDouble();
  }
}

/// 判断点是否在矩形内（供外部使用）。
bool inRect(V2 p, Rect r) =>
    p.x >= r.left && p.x <= r.right && p.y >= r.top && p.y <= r.bottom;

/// 画一只小鸟（画布坐标为世界坐标，pos 为小鸟中心）。
void paintBird(
  Canvas canvas,
  V2 pos,
  double r,
  BirdType type, {
  double angle = 0,
  bool glow = false,
  int id = 0,
  double time = 0,
}) {
  canvas.save();
  canvas.translate(pos.x, pos.y);
  canvas.rotate(angle);

  if (glow) {
    final pulse = 0.45 + 0.35 * math.sin(time * 12);
    canvas.drawCircle(
      Offset.zero,
      r * 1.55,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Color.fromRGBO(255, 240, 120, pulse),
    );
    canvas.drawCircle(
      Offset.zero,
      r * 1.35,
      Paint()..color = Color.fromRGBO(255, 240, 120, 0.14),
    );
  }

  final Color body;
  final Color dark;
  final Color belly;
  switch (type) {
    case BirdType.red:
      body = const Color(0xFFE23B2E);
      dark = const Color(0xFF8E1B12);
      belly = const Color(0xFFF9E4C8);
    case BirdType.yellow:
      body = const Color(0xFFFFD93B);
      dark = const Color(0xFFA97F00);
      belly = const Color(0xFFFFF4B8);
    case BirdType.black:
      body = const Color(0xFF2F3038);
      dark = const Color(0xFF121216);
      belly = const Color(0xFF55575F);
  }

  // 尾羽
  final tail = Paint()..color = dark;
  canvas.drawPath(
    Path()
      ..moveTo(-r * 0.82, -r * 0.28)
      ..lineTo(-r * 1.36, -r * 0.5)
      ..lineTo(-r * 1.08, -r * 0.06)
      ..lineTo(-r * 1.38, r * 0.12)
      ..lineTo(-r * 0.86, r * 0.28)
      ..close(),
    tail,
  );

  // 头顶羽毛
  canvas.drawPath(
    Path()
      ..moveTo(-r * 0.18, -r * 0.86)
      ..lineTo(-r * 0.02, -r * 1.32)
      ..lineTo(r * 0.22, -r * 0.9)
      ..close(),
    Paint()..color = body,
  );
  canvas.drawPath(
    Path()
      ..moveTo(r * 0.1, -r * 0.88)
      ..lineTo(r * 0.42, -r * 1.22)
      ..lineTo(r * 0.46, -r * 0.78)
      ..close(),
    Paint()..color = body,
  );

  // 身体
  canvas.drawCircle(Offset.zero, r, Paint()..color = body);
  // 肚皮
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(0, r * 0.46),
      width: r * 1.3,
      height: r * 0.86,
    ),
    Paint()..color = belly,
  );
  // 轮廓
  canvas.drawCircle(
    Offset.zero,
    r,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2, r * 0.11)
      ..color = dark,
  );
  // 高光
  canvas.drawCircle(
    Offset(-r * 0.4, -r * 0.52),
    r * 0.2,
    Paint()..color = const Color(0x44FFFFFF),
  );

  // 眼睛
  final white = Paint()..color = const Color(0xFFFFFFFF);
  final black = Paint()..color = const Color(0xFF1B1B1F);
  final e1 = Offset(r * 0.2, -r * 0.26);
  final e2 = Offset(r * 0.66, -r * 0.2);
  canvas.drawCircle(e1, r * 0.26, white);
  canvas.drawCircle(e2, r * 0.24, white);
  canvas.drawCircle(e1 + Offset(r * 0.06, 0), r * 0.12, black);
  canvas.drawCircle(e2 + Offset(r * 0.06, 0), r * 0.11, black);

  // 怒眉
  final brow = Paint()
    ..color = const Color(0xFF1B1B1F)
    ..strokeWidth = math.max(2.2, r * 0.15)
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  canvas.drawLine(
    Offset(-r * 0.02, -r * 0.68),
    Offset(r * 0.44, -r * 0.46),
    brow,
  );
  canvas.drawLine(
    Offset(r * 0.52, -r * 0.48),
    Offset(r * 0.94, -r * 0.62),
    brow,
  );

  // 嘴
  final beak = Paint()..color = const Color(0xFFFF9B1F);
  canvas.drawPath(
    Path()
      ..moveTo(r * 0.76, -r * 0.06)
      ..lineTo(r * 1.42, r * 0.08)
      ..lineTo(r * 0.76, r * 0.3)
      ..close(),
    beak,
  );
  canvas.drawLine(
    Offset(r * 0.8, r * 0.1),
    Offset(r * 1.3, r * 0.08),
    Paint()
      ..color = const Color(0xFFB86A00)
      ..strokeWidth = math.max(1.2, r * 0.06),
  );

  // 黑鸟的引线
  if (type == BirdType.black) {
    canvas.drawLine(
      Offset(r * 0.1, -r * 1.06),
      Offset(r * 0.34, -r * 1.5),
      Paint()
        ..color = const Color(0xFF6B5B3A)
        ..strokeWidth = math.max(2, r * 0.1)
        ..strokeCap = StrokeCap.round,
    );
    final spark = 0.6 + 0.4 * math.sin(time * 16);
    canvas.drawCircle(
      Offset(r * 0.34, -r * 1.5),
      r * 0.24 * spark + 1,
      Paint()..color = const Color(0xFFFFB03A),
    );
    canvas.drawCircle(
      Offset(r * 0.34, -r * 1.5),
      r * 0.12 * spark,
      Paint()..color = const Color(0xFFFFF3B0),
    );
  }

  // 小细节：种子编号让每只略微不同（保持稳定）
  if (id.isOdd) {
    canvas.drawCircle(
      Offset(-r * 0.15, -r * 0.1),
      r * 0.1,
      Paint()..color = Color.fromRGBO(255, 255, 255, 0.18),
    );
  }

  canvas.restore();
}
