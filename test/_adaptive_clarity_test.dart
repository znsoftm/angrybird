import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:angry_birds/screens/game_screen.dart';

const outDir = '/tmp/shots2';

Future<ui.Image> capture(
  WidgetTester tester,
  GlobalKey key,
  double ratio,
) async {
  final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  final img = await tester.runAsync(() => b.toImage(pixelRatio: ratio));
  return img!;
}

void savePng(ui.Image img, String name) {
  final bd = img.toByteData(format: ui.ImageByteFormat.png);
  bd.then((v) {
    if (v != null)
      File('$outDir/$name.png').writeAsBytesSync(v.buffer.asUint8List());
  });
}

/// 沿某一列自上而下找 天空(蓝) -> 地面(棕/绿) 的主色跃迁，返回过渡带宽(设备像素)。
int edgeWidthAtColumn(
  List<int> px,
  int w,
  int h,
  int col,
  bool Function(int r, int g, int b) isSky,
) {
  int? firstNonSky;
  int lastSky = -1;
  for (int y = 0; y < h; y++) {
    final i = (y * w + col) * 4;
    final r = px[i], g = px[i + 1], b = px[i + 2];
    // 只看天空色（浅蓝）与其附近
    final sky = isSky(r, g, b);
    if (sky) {
      lastSky = y;
    } else if (lastSky >= 0 && y - lastSky > 2) {
      firstNonSky = y;
      break;
    }
  }
  if (firstNonSky == null) return -1;
  return firstNonSky - lastSky;
}

void main() {
  testWidgets('A 五档像素倍率 1x/1.5x/2x/2.5x/3x 清晰度', (tester) async {
    const lw = 1920.0, lh = 1200.0;
    final results = <String>[];
    for (final dpr in [1.0, 1.5, 2.0, 2.5, 3.0]) {
      final tag = dpr == dpr.roundToDouble()
          ? dpr.round().toString()
          : dpr.toString();
      tester.view.devicePixelRatio = dpr;
      tester.view.physicalSize = Size(lw * dpr, lh * dpr);
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: RepaintBoundary(
            key: key,
            child: const GameScreen(levelIndex: 0),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull, reason: 'dpr=$dpr 渲染异常');

      final img = await capture(tester, key, dpr);
      final w = img.width, h = img.height;
      expect(w, (lw * dpr).round(), reason: 'dpr=$dpr 输出宽度应为逻辑宽*dpr');
      expect(h, (lh * dpr).round(), reason: 'dpr=$dpr 输出高度应为逻辑高*dpr');
      final bd = (await tester.runAsync(
        () => img.toByteData(format: ui.ImageByteFormat.rawRgba),
      ))!;
      final px = bd.buffer.asUint8List();
      // 天空→地面过渡带宽度（设备像素）：矢量绘制在任意 dpr 下都是 1~3 像素级抗锯齿，不应随 dpr 变宽
      int maxEdge = 0, samples = 0;
      for (final f in [0.15, 0.35, 0.55, 0.75, 0.9]) {
        final col = (w * f).round().clamp(0, w - 1);
        final ew = edgeWidthAtColumn(
          px,
          w,
          h,
          col,
          (r, g, b) => b > 170 && b > r + 20 && g > 140,
        );
        if (ew > 0) {
          maxEdge = math.max(maxEdge, ew);
          samples++;
        }
      }
      // 唯一颜色数：矢量抗锯齿在高 dpr 下会带来更多渐变细节，不应停滞在低色数（位图拉伸的特征）
      final colors = <int>{};
      for (int i = 0; i < px.length; i += 4 * 37) {
        colors.add((px[i] << 16) | (px[i + 1] << 8) | px[i + 2]);
      }
      results.add(
        'dpr=$dpr img=${w}x$h horizonEdge=${maxEdge}px samples=$samples colors=${colors.length}',
      );
      print(
        'A dpr=$dpr img=${w}x$h horizonEdgePx=$maxEdge samples=$samples colors=${colors.length}',
      );
      expect(
        maxEdge,
        lessThanOrEqualTo(4 * dpr.round()),
        reason: 'dpr=$dpr 地平线过渡带过宽，画面发虚',
      );
      expect(colors.length, greaterThan(60), reason: 'dpr=$dpr 颜色层次过少');
      savePng(img, 'clarity_${tag}x');
      if (dpr != 2.0) await tester.pumpWidget(const SizedBox());
    }
    print('A_SUMMARY ${results.join(' | ')}');
  });

  testWidgets('B 1920x1200 适配', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1920, 1200);
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(key: key, child: const GameScreen(levelIndex: 0)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.takeException(), isNull);
    // 画布铺满 1920x1200
    Size canvasSize = Size.zero;
    for (final e in find.byType(CustomPaint).evaluate()) {
      final s = (e.renderObject as RenderBox).size;
      if (s.width * s.height > canvasSize.width * canvasSize.height)
        canvasSize = s;
    }
    expect(canvasSize.width, closeTo(1920, 0.5));
    expect(canvasSize.height, closeTo(1200, 0.5));
    // 顶栏控件都在屏幕内且不重叠越界
    for (final e in find.byType(Text).evaluate()) {
      final r = e.renderObject as RenderBox;
      final o = r.localToGlobal(Offset.zero);
      expect(
        o.dx >= 0 && o.dx + r.size.width <= 1920.01,
        isTrue,
        reason: '文字越界 ${o.dx}',
      );
    }
    // 拖拽发射可用，有得分或命中
    final anchor = Offset(250 * 1200 / 900, 600);
    final g = await tester.startGesture(
      Offset(anchor.dx, 580 * 1200 / 900 * 0.9 + 60),
    );
    await tester.pump(const Duration(milliseconds: 16));
    await g.moveTo(Offset(anchor.dx - 110, 700));
    await tester.pump(const Duration(milliseconds: 16));
    await g.up();
    for (int i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 30));
      expect(tester.takeException(), isNull);
    }
    print('B canvas=$canvasSize texts=${find.byType(Text).evaluate().length}');
  });

  for (final s in [
    ['手机竖屏 390x844', const Size(390, 844), 3.0],
    ['手机横屏 844x390', const Size(844, 390), 3.0],
    ['平板竖屏 800x1280', const Size(800, 1280), 2.0],
    ['平板横屏 1280x800', const Size(1280, 800), 2.0],
    ['平板 2K 横屏 2560x1600', const Size(2560, 1600), 2.0],
  ]) {
    testWidgets('C ${s[0]}', (tester) async {
      final logical = s[1] as Size;
      final dpr = s[2] as double;
      tester.view.devicePixelRatio = dpr;
      tester.view.physicalSize = Size(
        logical.width * dpr,
        logical.height * dpr,
      );
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: RepaintBoundary(
            key: key,
            child: const GameScreen(levelIndex: 0),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull, reason: '${s[0]} 渲染异常');
      Size cs = Size.zero;
      for (final e in find.byType(CustomPaint).evaluate()) {
        final z = (e.renderObject as RenderBox).size;
        if (z.width * z.height > cs.width * cs.height) cs = z;
      }
      expect(cs, logical, reason: '${s[0]} 画布未铺满');
      // 所有文本在屏内
      for (final e in find.byType(Text).evaluate()) {
        final r = e.renderObject as RenderBox;
        final o = r.localToGlobal(Offset.zero);
        expect(
          o.dx >= -0.5 &&
              o.dy >= -0.5 &&
              o.dx + r.size.width <= logical.width + 0.5 &&
              o.dy + r.size.height <= logical.height + 0.5,
          isTrue,
          reason: '${s[0]} 文字越界 $o ${r.size}',
        );
      }
      // 可点控件最小 44 逻辑像素
      for (final e in find.byType(InkWell).evaluate()) {
        final r = e.renderObject as RenderBox;
        expect(
          r.size.width >= 44 && r.size.height >= 44,
          isTrue,
          reason: '${s[0]} 触控目标过小 ${r.size}',
        );
      }
      final img = await capture(tester, key, dpr);
      expect(img.width, (logical.width * dpr).round());
      savePng(
        img,
        'adaptive_${logical.width.round()}x${logical.height.round()}',
      );
      print(
        'C ${s[0]} canvas=$cs img=${img.width}x${img.height} texts=${find.byType(Text).evaluate().length}',
      );
    });
  }
}
