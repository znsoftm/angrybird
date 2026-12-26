import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

import '../game/audio.dart';
import '../game/entities.dart';
import '../game/game.dart';
import '../game/levels.dart';
import '../game/painter.dart';
import '../game/viewport.dart';

class GameScreen extends StatefulWidget {
  final int levelIndex;
  const GameScreen({super.key, required this.levelIndex});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late Game game;
  Duration _last = Duration.zero;
  bool _resultShown = false;
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    game = Game(widget.levelIndex);
    GameAudio.instance.ensureLoaded();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    GameAudio.instance.updateStretch(null);
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    final step = dt <= 0 ? 1 / 60 : (dt > 0.1 ? 1 / 60 : dt);
    game.update(step);
    GameAudio.instance.updateStretch(game.dragging ? game.pullRatio : null);
    if (game.sfxCues.isNotEmpty) {
      final cues = List<SfxCue>.of(game.sfxCues);
      game.sfxCues.clear();
      for (final c in cues) {
        GameAudio.instance.playCue(c);
      }
    }
    if (game.isOver && !_resultShown) {
      _resultShown = true;
      _scheduleDialog();
    }
    setState(() {});
  }

  void _scheduleDialog() {
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted || _dialogOpen) return;
      _dialogOpen = true;
      _showResultDialog();
    });
  }

  void _showResultDialog() {
    final won = game.phase == GamePhase.won;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _ResultDialog(
        won: won,
        score: game.score,
        stars: game.stars,
        bonus: game.bonus,
        levelIndex: game.levelIndex,
        onReplay: () {
          Navigator.of(ctx).pop();
          _dialogOpen = false;
          game.restart();
          _resultShown = false;
          setState(() {});
        },
        onNext: game.levelIndex + 1 < kLevels.length
            ? () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => GameScreen(levelIndex: game.levelIndex + 1),
                  ),
                );
              }
            : null,
        onMenu: () {
          Navigator.of(ctx).pop();
          Navigator.of(context).pop();
        },
      ),
    );
  }

  void _restart() {
    setState(() {
      game.restart();
      _resultShown = false;
    });
  }

  String? _abilityHintText() {
    final b = game.flyingBird;
    if (b == null || b.usedAbility) return null;
    switch (b.birdType) {
      case BirdType.red:
        return null;
      case BirdType.yellow:
        return '点击屏幕：黄鸟加速冲刺';
      case BirdType.black:
        return '点击屏幕：黑鸟引爆';
    }
  }

  @override
  Widget build(BuildContext context) {
    final ability = _abilityHintText();
    final aimingHint = (game.phase == GamePhase.aiming &&
            game.birdCursor == 0 &&
            game.score == 0)
        ? '按住弹弓上的小鸟向后拉，松手发射'
        : null;

    return Scaffold(
      backgroundColor: const Color(0xFF6EC6F2),
      body: SizedBox.expand(
        child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: _buildGameArea()),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _buildTopBar(),
          ),
          if (ability != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: 24 + MediaQuery.of(context).padding.bottom),
                child: _hintPill(ability, const Color(0xFFFFC83D)),
              ),
            ),
          if (ability == null && aimingHint != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: 24 + MediaQuery.of(context).padding.bottom),
                child: _hintPill(aimingHint, Colors.white),
              ),
            ),
        ],
        ),
      ),
    );
  }

  Widget _hintPill(String text, Color color) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: _hintPillInner(text, color),
    );
  }

  Widget _hintPillInner(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xCC1B2430),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildGameArea() {
    return LayoutBuilder(
      builder: (context, c) {
        final size = Size(c.maxWidth, c.maxHeight);
        // 自适应视口：任意宽高比都等比铺满整屏，16:9 之外的区域由背景延展。
        final view = GameViewport.fit(size);
        game.viewLeft = view.left;
        game.viewRight = view.right;
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) =>
              game.pointerDown(view.screenToWorld(e.localPosition)),
          onPointerMove: (e) =>
              game.pointerMove(view.screenToWorld(e.localPosition)),
          onPointerUp: (_) => game.pointerUp(),
          onPointerCancel: (_) => game.pointerUp(),
          child: CustomPaint(
            size: size,
            painter: GamePainter(game, view),
          ),
        );
      },
    );
  }

  Widget _buildTopBar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: LayoutBuilder(
          builder: (context, c) {
            // 手机等窄屏：文案收紧 + 左侧信息组自适应缩放，保证顶栏永不溢出。
            final compact = c.maxWidth < 520;
            final levelLabel =
                compact ? '第${game.levelIndex + 1}关' : '第 ${game.levelIndex + 1} 关';
            final birdsLabel =
                compact ? '鸟×${game.birdsLeft}' : '剩余小鸟 ${game.birdsLeft}';
            final scoreLabel = compact ? '分 ${game.score}' : '得分 ${game.score}';
            return Row(
              children: [
                _roundButton(Icons.arrow_back_rounded,
                    () => Navigator.of(context).pop()),
                const SizedBox(width: 10),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _chip(levelLabel, compact: compact),
                          const SizedBox(width: 8),
                          _chip(birdsLabel, compact: compact),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _chip(scoreLabel, compact: compact),
                const SizedBox(width: 10),
                _roundButton(
                    GameAudio.instance.muted
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded, () {
                  setState(() {
                    GameAudio.instance.muted = !GameAudio.instance.muted;
                  });
                }),
                const SizedBox(width: 10),
                _roundButton(Icons.refresh_rounded, _restart),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _roundButton(IconData icon, VoidCallback onTap) {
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

  Widget _chip(String text, {bool compact = false}) {
    return Container(
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 10, vertical: 7)
          : const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xCCFFFFFF),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Color(0x22000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Text(
        text,
        style: TextStyle(
          color: const Color(0xFF3A2A1A),
          fontSize: compact ? 14 : 16,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

}

// ---------------------------------------------------------------- 结算面板

class _ResultDialog extends StatelessWidget {
  final bool won;
  final int score;
  final int stars;
  final int bonus;
  final int levelIndex;
  final VoidCallback onReplay;
  final VoidCallback? onNext;
  final VoidCallback onMenu;

  const _ResultDialog({
    required this.won,
    required this.score,
    required this.stars,
    required this.bonus,
    required this.levelIndex,
    required this.onReplay,
    required this.onNext,
    required this.onMenu,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        width: 380,
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E7),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFF7A4A1F), width: 4),
          boxShadow: const [
            BoxShadow(color: Color(0x55000000), blurRadius: 24, offset: Offset(0, 10)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              won ? '关卡完成！' : '小猪还活着…',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Color(0xFF5A3410),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              won ? '第 ${levelIndex + 1} 关 通过' : '第 ${levelIndex + 1} 关 挑战失败',
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF8A6A48),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            if (won) _starsRow() else _failedFace(),
            const SizedBox(height: 16),
            if (won) ...[
              _scoreRow('本局得分', '$score'),
              if (bonus > 0)
                _scoreRow('剩余小鸟奖励', '+$bonus', highlight: true),
            ] else
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '把弹弓拉得更满一些，或者试试先打掉支撑的木头，让整座塔倒下来。',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Color(0xFF7A5C3E), height: 1.5),
                ),
              ),
            const SizedBox(height: 20),
            if (won && onNext != null)
              SizedBox(
                width: double.infinity,
                child: _button('下一关', const Color(0xFF5FBF4B), Colors.white, onNext!),
              ),
            if (won && onNext == null)
              SizedBox(
                width: double.infinity,
                child: _button('你已通关全部关卡！返回菜单', const Color(0xFF5FBF4B),
                    Colors.white, onMenu),
              ),
            if (!won) ...[
              SizedBox(
                width: double.infinity,
                child: _button('再试一次', const Color(0xFFE23B2E), Colors.white, onReplay),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: _button('返回菜单', const Color(0xFFE8DCC4), const Color(0xFF5A3410), onMenu),
              ),
            ] else ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: _button('重玩本关', const Color(0xFFE8DCC4), const Color(0xFF5A3410), onReplay),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: onMenu,
                child: const Text(
                  '返回菜单',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF8A6A48),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _starsRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        final filled = i < stars;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Icon(
            filled ? Icons.star_rounded : Icons.star_rounded,
            size: 52,
            color: filled ? const Color(0xFFFFC83D) : const Color(0xFFE0D5BE),
            shadows: filled
                ? const [Shadow(color: Color(0x66B07800), blurRadius: 6, offset: Offset(0, 3))]
                : null,
          ),
        );
      }),
    );
  }

  Widget _failedFace() {
    return Container(
      width: 90,
      height: 90,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFF7BC043),
      ),
      child: const Icon(Icons.sentiment_dissatisfied_rounded, size: 54, color: Color(0xFFFFFFFF)),
    );
  }

  Widget _scoreRow(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 15, color: Color(0xFF7A5C3E), fontWeight: FontWeight.w600),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: highlight ? 20 : 18,
              fontWeight: FontWeight.w900,
              color: highlight ? const Color(0xFFD98200) : const Color(0xFF5A3410),
            ),
          ),
        ],
      ),
    );
  }

  Widget _button(String text, Color bg, Color fg, VoidCallback onTap) {
    return FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
      ),
      child: Text(text),
    );
  }
}
