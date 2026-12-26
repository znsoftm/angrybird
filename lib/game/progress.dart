import 'levels.dart';

/// 关卡进度（内存中保存，单次运行内有效）。
class GameProgress {
  static final List<int> stars = List<int>.filled(kLevels.length, 0);
  static final List<int> best = List<int>.filled(kLevels.length, 0);

  static int get totalStars => stars.fold(0, (a, b) => a + b);

  static void record(int index, int starCount, int score) {
    if (index < 0 || index >= stars.length) return;
    if (starCount > stars[index]) stars[index] = starCount;
    if (score > best[index]) best[index] = score;
  }

  static bool get allCleared => stars.every((s) => s > 0);

  static void reset() {
    for (int i = 0; i < stars.length; i++) {
      stars[i] = 0;
      best[i] = 0;
    }
  }
}
