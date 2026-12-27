import 'package:material_ui/material_ui.dart';

import '../game/entities.dart';
import '../game/levels.dart';
import '../game/painter.dart';
import '../game/progress.dart';
import '../game/vec.dart';
import 'game_screen.dart';

class LevelSelectScreen extends StatefulWidget {
  const LevelSelectScreen({super.key});

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  Future<void> _openLevel(int index) async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => GameScreen(levelIndex: index)));
    if (mounted) setState(() {});
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFFF8E7),
        title: const Text(
          '重置进度？',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: Color(0xFF5A3410),
          ),
        ),
        content: const Text(
          '所有关卡的星星和最高分都会被清空。',
          style: TextStyle(color: Color(0xFF7A5C3E)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE23B2E),
            ),
            child: const Text('重置'),
          ),
        ],
      ),
    );
    if (ok == true) {
      GameProgress.reset();
      setState(() {});
    }
  }

  Color _difficultyColor(String d) {
    switch (d) {
      case '入门':
        return const Color(0xFF5FBF4B);
      case '简单':
        return const Color(0xFF3FA7B5);
      case '中等':
        return const Color(0xFFF0972B);
      case '困难':
        return const Color(0xFFE23B2E);
      case '专家':
        return const Color(0xFF9B4FD1);
      case '地狱':
        return const Color(0xFF6E1414);
      default:
        return const Color(0xFF8A6A48);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalStars = kLevels.length * 3;
    final earned = GameProgress.totalStars;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF4FB3E8), Color(0xFFC9ECFA), Color(0xFFE9F7E0)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 顶部栏
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Row(
                  children: [
                    _iconButton(
                      Icons.arrow_back_rounded,
                      () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        '选择关卡',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF2F4A1E),
                          shadows: [
                            Shadow(
                              color: Color(0x55FFFFFF),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xCCFFFFFF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFFFC83D),
                            size: 22,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$earned / $totalStars',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF5A3410),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // 关卡列表
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: LayoutBuilder(
                      builder: (context, box) {
                        // 横屏/平板宽度足够时排两列，手机上也能一屏看到 4 个关卡。
                        final twoCol = box.maxWidth >= 620;
                        final rows = twoCol
                            ? (kLevels.length + 1) ~/ 2
                            : kLevels.length;
                        return ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                          itemCount: twoCol ? rows + 1 : kLevels.length + 1,
                          itemBuilder: (context, i) {
                            if (twoCol) {
                              if (i == rows) {
                                return Center(
                                  child: TextButton(
                                    onPressed: _confirmReset,
                                    child: const Text(
                                      '重置进度',
                                      style: TextStyle(
                                        color: Color(0xFF8A6A48),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                );
                              }
                              final a = i * 2;
                              final b = a + 1;
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: _levelCard(a)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: b < kLevels.length
                                        ? _levelCard(b)
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              );
                            }
                            if (i == kLevels.length) {
                              return Center(
                                child: TextButton(
                                  onPressed: _confirmReset,
                                  child: const Text(
                                    '重置进度',
                                    style: TextStyle(
                                      color: Color(0xFF8A6A48),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              );
                            }
                            return _levelCard(i);
                          },
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _levelCard(int i) {
    final level = kLevels[i];
    final stars = GameProgress.stars[i];
    final best = GameProgress.best[i];
    final dc = _difficultyColor(level.difficulty);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: const Color(0xFFFFFBF2),
        borderRadius: BorderRadius.circular(22),
        elevation: 4,
        shadowColor: const Color(0x44000000),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _openLevel(i),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                // 关卡序号
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: dc,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 6,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // 名称 + 难度 + 小鸟
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              level.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF4A2E10),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: dc.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              level.difficulty,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: dc,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          children: [
                            for (final b in level.birds)
                              Padding(
                                padding: const EdgeInsets.only(right: 2),
                                child: SizedBox(
                                  width: 26,
                                  height: 26,
                                  child: CustomPaint(
                                    painter: _BirdIconPainter(b),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // 星星与最高分
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: List.generate(3, (k) {
                        final on = k < stars;
                        return Icon(
                          Icons.star_rounded,
                          size: 26,
                          color: on
                              ? const Color(0xFFFFC83D)
                              : const Color(0xFFE3D8C2),
                        );
                      }),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      best > 0 ? '最高分 $best' : '未通关',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: best > 0
                            ? const Color(0xFF8A6A48)
                            : const Color(0xFFB9A98E),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _iconButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: const Color(0xCCFFFFFF),
      shape: const CircleBorder(),
      elevation: 2,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 24, color: const Color(0xFF3A2A1A)),
        ),
      ),
    );
  }
}

class _BirdIconPainter extends CustomPainter {
  final BirdType type;
  _BirdIconPainter(this.type);

  @override
  void paint(Canvas canvas, Size size) {
    paintBird(
      canvas,
      V2(size.width / 2, size.height / 2 + 1),
      11,
      type,
      time: 0,
    );
  }

  @override
  bool shouldRepaint(covariant _BirdIconPainter oldDelegate) =>
      oldDelegate.type != type;
}
