import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import 'levels.dart';
import 'vec.dart';

/// 自适应视口：把 1600x900 的逻辑世界等比缩放后完整放进任意屏幕尺寸，
/// 屏幕上多出来的空间由背景延展填满（水平居中，垂直贴底，地面永远贴屏幕下沿）。
class GameViewport {
  /// 每个逻辑单位对应的屏幕像素。
  final double scale;

  /// 屏幕可见区域在逻辑坐标中的范围。
  final double left;
  final double top;
  final double right;
  final double bottom;

  const GameViewport({
    required this.scale,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  factory GameViewport.fit(Size size) {
    final s = math.min(size.width / kWorldW, size.height / kWorldH);
    final scale = s <= 0 ? 1.0 : s;
    final visW = size.width / scale;
    final visH = size.height / scale;
    final extraW = math.max(0.0, visW - kWorldW);
    final left = -extraW / 2;
    final top = kWorldH - visH;
    return GameViewport(
      scale: scale,
      left: left,
      top: top,
      right: left + visW,
      bottom: top + visH,
    );
  }

  /// 屏幕像素 → 逻辑坐标。
  V2 screenToWorld(Offset p) =>
      V2(p.dx / scale + left, p.dy / scale + top);

  @override
  bool operator ==(Object other) =>
      other is GameViewport &&
      other.scale == scale &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(scale, left, top, right, bottom);
}
