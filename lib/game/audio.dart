import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'game.dart' show SfxCue, SfxId;

/// 每个音效的资源、并发声道数、最小重放间隔（毫秒）与基准音量。
class _Spec {
  final String asset;
  final int voices;
  final int minGapMs;
  final double volume;
  const _Spec(this.asset, this.voices, this.minGapMs, this.volume);
}

const String _stretchAsset = 'audio/slingshot_stretch.wav';

const Map<SfxId, _Spec> _specs = {
  SfxId.slingshotLaunch: _Spec('audio/slingshot_launch.wav', 2, 60, 0.95),
  SfxId.birdFly: _Spec('audio/bird_fly.wav', 2, 80, 0.7),
  SfxId.impactWood: _Spec('audio/impact_wood.wav', 4, 45, 0.8),
  SfxId.impactStone: _Spec('audio/impact_stone.wav', 4, 45, 0.85),
  SfxId.impactIce: _Spec('audio/impact_ice.wav', 4, 45, 0.8),
  SfxId.breakWood: _Spec('audio/break_wood.wav', 3, 50, 0.9),
  SfxId.breakStone: _Spec('audio/break_stone.wav', 3, 50, 0.95),
  SfxId.breakIce: _Spec('audio/break_ice.wav', 3, 50, 0.9),
  SfxId.pigHit: _Spec('audio/pig_hit.wav', 3, 70, 0.8),
  SfxId.pigPop: _Spec('audio/pig_pop.wav', 3, 60, 0.95),
  SfxId.explosion: _Spec('audio/explosion.wav', 1, 100, 1.0),
  SfxId.score: _Spec('audio/score.wav', 2, 90, 0.55),
  SfxId.levelClear: _Spec('audio/level_clear.wav', 1, 500, 0.95),
  SfxId.levelFail: _Spec('audio/level_fail.wav', 1, 500, 0.9),
};

/// 游戏音效播放器：预加载音频池，撞击/碎裂类音效可叠放，拉弓音按拉距连续变调。
class GameAudio {
  GameAudio._();
  static final GameAudio instance = GameAudio._();

  bool _muted = false;
  bool get muted => _muted;
  set muted(bool v) {
    _muted = v;
    if (v) updateStretch(null);
  }

  bool _loaded = false;
  bool _loading = false;
  final Map<SfxId, AudioPool> _pools = {};
  final Map<SfxId, int> _lastPlay = {};
  final Stopwatch _clock = Stopwatch()..start();

  AudioPlayer? _stretch;
  bool _stretchOn = false;
  double _stretchRate = 1;
  double _stretchVol = 0;

  /// 预加载所有音效；任何平台/插件错误都静默忽略，游戏本身不受影响。
  Future<void> ensureLoaded() async {
    if (_loaded || _loading) return;
    _loading = true;
    for (final entry in _specs.entries) {
      try {
        final pool = await AudioPool.createFromAsset(
          path: entry.value.asset,
          maxPlayers: entry.value.voices,
          minPlayers: 1,
        );
        _pools[entry.key] = pool;
      } catch (err) {
        debugPrint('GameAudio: load ${entry.value.asset} failed: $err');
      }
    }
    try {
      final p = AudioPlayer();
      await p.setReleaseMode(ReleaseMode.loop);
      await p.setSource(AssetSource(_stretchAsset));
      await p.setVolume(0);
      _stretch = p;
    } catch (err) {
      debugPrint('GameAudio: stretch player unavailable: $err');
    }
    _loaded = true;
    _loading = false;
  }

  void playCue(SfxCue cue) => play(cue.id, gain: cue.gain, rate: cue.rate);

  /// 播放单个音效；rate 仅对单声道池中独立播放器有意义，这里用音量/节流控制。
  void play(SfxId id, {double gain = 1.0, double rate = 1.0}) {
    if (_muted) return;
    final spec = _specs[id];
    if (spec == null) return;
    final now = _clock.elapsedMilliseconds;
    final last = _lastPlay[id] ?? -1 << 30;
    if (now - last < spec.minGapMs) return;
    _lastPlay[id] = now;
    final pool = _pools[id];
    if (pool == null) return;
    final vol = (spec.volume * gain).clamp(0.0, 1.0).toDouble();
    unawaited(
      pool.start(volume: vol).then((_) {}).catchError((Object err) {
        debugPrint('GameAudio: play $id failed: $err');
      }),
    );
  }

  /// 拉弓音：ratio 为 0~1 的拉距比例，null 表示松手/取消，停止循环。
  void updateStretch(double? ratio) {
    final p = _stretch;
    if (p == null) return;
    if (ratio == null || _muted || ratio < 0.08) {
      if (_stretchOn) {
        _stretchOn = false;
        unawaited(_safe(p.stop));
      }
      return;
    }
    final r = ratio.clamp(0.0, 1.0);
    final vol = 0.3 + 0.65 * r;
    final rate = 0.72 + 0.55 * r;
    if (!_stretchOn) {
      _stretchOn = true;
      _stretchVol = vol;
      _stretchRate = rate;
      unawaited(() async {
        try {
          await p.stop();
          await p.setVolume(vol);
          await p.setPlaybackRate(rate);
          await p.resume();
        } catch (err) {
          debugPrint('GameAudio: stretch start failed: $err');
        }
      }());
      return;
    }
    if ((vol - _stretchVol).abs() > 0.05) {
      _stretchVol = vol;
      final v = vol;
      unawaited(_safe(() => p.setVolume(v)));
    }
    if ((rate - _stretchRate).abs() > 0.03) {
      _stretchRate = rate;
      final r2 = rate;
      unawaited(_safe(() => p.setPlaybackRate(r2)));
    }
  }

  Future<void> _safe(Future<void> Function() fn) async {
    try {
      await fn();
    } catch (err) {
      debugPrint('GameAudio: $err');
    }
  }
}
