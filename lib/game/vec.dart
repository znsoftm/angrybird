import 'dart:math' as math;

/// 极简二维向量。
class V2 {
  double x;
  double y;

  V2(this.x, this.y);
  V2.zero()
      : x = 0,
        y = 0;

  V2 operator +(V2 o) => V2(x + o.x, y + o.y);
  V2 operator -(V2 o) => V2(x - o.x, y - o.y);
  V2 operator *(double s) => V2(x * s, y * s);

  V2 clone() => V2(x, y);

  double get lengthSq => x * x + y * y;
  double get length => math.sqrt(x * x + y * y);

  void set(V2 o) {
    x = o.x;
    y = o.y;
  }

  void addScaled(V2 o, double s) {
    x += o.x * s;
    y += o.y * s;
  }
}
