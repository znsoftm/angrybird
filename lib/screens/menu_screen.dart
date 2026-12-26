import 'package:material_ui/material_ui.dart';

import '../game/entities.dart';
import '../game/levels.dart';
import '../game/painter.dart';
import '../game/vec.dart';
import 'level_select_screen.dart';
import '../update/update_dialog.dart';
import '../update/update_service.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  void _showHowTo(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFFFF8E7),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.help_rounded, color: Color(0xFFE23B2E)),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      '玩法说明',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF5A3410),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF8A6A48)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _rule(Icons.pan_tool_alt_rounded, '拉弓发射', '按住弹弓上的小鸟向后拖动，白色虚线是预测轨迹。拉得越远，飞得越猛。'),
              _rule(Icons.touch_app_rounded, '点击技能', '飞行途中点击屏幕：黄鸟加速冲刺，黑鸟原地爆炸，可以炸塌整座塔。'),
              _rule(Icons.pets_rounded, '消灭小猪', '撞碎木块、冰块和石块，把每一只绿猪都消灭就能过关。'),
              _rule(Icons.star_rounded, '三星评价', '每只没用完的小鸟都能加分并提升星级，试试用最少的小鸟通关。'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rule(IconData icon, String title, String desc) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: Color(0xFFFFE8B8),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 22, color: const Color(0xFFB5661A)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF5A3410),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: Color(0xFF7A5C3E),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF4FB3E8),
                    Color(0xFFA8E0FA),
                    Color(0xFFD9F4D0),
                    Color(0xFF6FBF4A),
                  ],
                  stops: [0.0, 0.4, 0.72, 1.0],
                ),
              ),
              child: CustomPaint(painter: _MenuBackdropPainter()),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 标志小鸟
                      SizedBox(
                        width: 150,
                        height: 150,
                        child: CustomPaint(
                          painter: _LogoBirdPainter(),
                        ),
                      ),
                      const SizedBox(height: 6),
                      _title(),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xCCFFFFFF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          '弹弓 · 撞塔 · 消灭绿猪',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF5A3410),
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 36),
                      _bigButton(
                        context,
                        '开始游戏',
                        Icons.play_arrow_rounded,
                        const Color(0xFFE23B2E),
                        Colors.white,
                        () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const LevelSelectScreen()),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _bigButton(
                        context,
                        '玩法说明',
                        Icons.menu_book_rounded,
                        const Color(0xFFF6E7C8),
                        const Color(0xFF5A3410),
                        () => _showHowTo(context),
                      ),
                      const SizedBox(height: 14),
                      _bigButton(
                        context,
                        '检查更新',
                        Icons.system_update_rounded,
                        const Color(0xFF2F8FD6),
                        Colors.white,
                        () => checkForUpdates(context, manual: true),
                      ),
                      const SizedBox(height: 20),
                      FutureBuilder<String>(
                        future: UpdateChecker.currentVersion(),
                        builder: (ctx, snap) => Text(
                          '版本 v${snap.data ?? '1.0.0'} · 共 ${kLevels.length} 个关卡 · Flutter 绘制与物理引擎',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xCC3A5A2A),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _title() {
    const text = '愤怒的小鸟';
    const base = TextStyle(
      fontSize: 54,
      fontWeight: FontWeight.w900,
      letterSpacing: 2,
      height: 1.2,
    );
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          text,
          style: base.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 12
              ..strokeJoin = StrokeJoin.round
              ..color = const Color(0xFF7A1E14),
          ),
        ),
        Text(
          text,
          style: base.copyWith(
            color: const Color(0xFFFFD84D),
            shadows: const [
              Shadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 4)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bigButton(
    BuildContext context,
    String text,
    IconData icon,
    Color bg,
    Color fg,
    VoidCallback onTap,
  ) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 28),
        label: Text(text),
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: bg == Colors.white ? const Color(0xFFD9C7A6) : const Color(0xFF9E2118),
              width: 3,
            ),
          ),
          elevation: 6,
          shadowColor: const Color(0x55000000),
          textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 2),
        ),
      ),
    );
  }
}

class _LogoBirdPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    paintBird(canvas, V2(size.width / 2, size.height / 2), 48, BirdType.red, time: 0);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 菜单背景：几朵云和远山、草地。
class _MenuBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // 云
    final cloud = Paint()..color = const Color(0xCCFFFFFF);
    void drawCloud(double x, double y, double s) {
      canvas.drawCircle(Offset(x, y), 30 * s, cloud);
      canvas.drawCircle(Offset(x + 34 * s, y + 6 * s), 24 * s, cloud);
      canvas.drawCircle(Offset(x - 32 * s, y + 8 * s), 22 * s, cloud);
      canvas.drawCircle(Offset(x + 8 * s, y - 18 * s), 24 * s, cloud);
    }

    drawCloud(w * 0.22, h * 0.16, 0.9);
    drawCloud(w * 0.78, h * 0.24, 0.7);
    drawCloud(w * 0.55, h * 0.10, 0.55);

    // 远山
    final hill = Paint()..color = const Color(0xAA5DAE4A);
    final p1 = Path()
      ..moveTo(0, h * 0.80)
      ..quadraticBezierTo(w * 0.22, h * 0.62, w * 0.48, h * 0.80)
      ..quadraticBezierTo(w * 0.72, h * 0.66, w, h * 0.82)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(p1, hill);

    // 近处草地
    final grass = Paint()..color = const Color(0xFF5BA83C);
    final p2 = Path()
      ..moveTo(0, h * 0.88)
      ..quadraticBezierTo(w * 0.3, h * 0.80, w * 0.6, h * 0.90)
      ..quadraticBezierTo(w * 0.85, h * 0.96, w, h * 0.87)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(p2, grass);

    // 草丛小装饰
    final bush = Paint()..color = const Color(0xFF4A9630);
    canvas.drawCircle(Offset(w * 0.12, h * 0.93), 26, bush);
    canvas.drawCircle(Offset(w * 0.86, h * 0.95), 32, bush);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
