// 第一章第 4 节观测关模拟（PH-111-b）：调节档位后，小车在固定路程上跑一遍，对照用时。
//
// 依据 决定 0023 第 1、4、5 条：物理只经 S-12 的 [AnimationService] 与资源键调用，
// 不直接依赖 Flame；服务未登记该键或引擎不可用时，用本文件的 widget 回退（决定 0023 第 4 条）。
// 模拟按平均速度 v = s / t 匀进，时间轴用真实秒数。无闪烁（决定 0043）。
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';

import 'ch01_observation.dart';

/// 观测关模拟的动画资源键（由共通按键登记 Flame 场景，未登记则走 widget 回退）。
final AnimationKey kObservationSimKey = AnimationKey(
  'physics.ch01.observation_sim',
);

/// 模拟控制器：纯逻辑，可用 [step] 手动推进，便于测试；界面用 Ticker 驱动。
class ObservationSimController extends ChangeNotifier {
  ObservationSimController({required this.scenario, AnimationService? service})
    : _handle = (service != null && service.isAvailable(kObservationSimKey))
          ? service.create(kObservationSimKey)
          : null;

  final ObservationScenario scenario;
  final AnimationHandle? _handle;

  int _level = 0;
  double _elapsed = 0;
  bool _running = false;
  bool _disposed = false;

  /// 是否经 S-12 封装创建了动画句柄（否则为纯 widget 回退）。
  bool get usesAnimationService => _handle != null;

  ObservationTrial get trial => scenario.trialAt(_level);
  int get levelIndex => _level;
  bool get running => _running;
  double get elapsedS => _elapsed;

  /// 小车已走过的路程占全程的比例，0 到 1。
  double get progress => (_elapsed / trial.timeS).clamp(0.0, 1.0).toDouble();
  bool get finished => _elapsed >= trial.timeS;

  /// 切换档位：模拟回到起点，不自动播放。
  void setLevel(int index) {
    if (index < 0 || index >= scenario.trials.length) {
      throw RangeError.range(index, 0, scenario.trials.length - 1, 'index');
    }
    _level = index;
    _elapsed = 0;
    _running = false;
    if (_handle != null && _handle.playState == AnimationPlayState.playing) {
      _handle.pause();
    }
    notifyListeners();
  }

  /// 从头播放。
  void play() {
    _elapsed = 0;
    _running = true;
    _handle?.play();
    notifyListeners();
  }

  /// 推进 [dt] 秒；到达终点后停止。
  void step(double dt) {
    if (!_running || dt <= 0) return;
    _elapsed += dt;
    if (finished) {
      _elapsed = trial.timeS;
      _running = false;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _handle?.dispose();
    super.dispose();
  }
}

/// 模拟视图：轨道上的小车，下方显示已用时间与路程。
class ObservationSimView extends StatefulWidget {
  const ObservationSimView({super.key, required this.controller});

  final ObservationSimController controller;

  @override
  State<ObservationSimView> createState() => _ObservationSimViewState();
}

class _ObservationSimViewState extends State<ObservationSimView>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  Duration _last = Duration.zero;

  ObservationSimController get _c => widget.controller;

  void _onTick(Duration now) {
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    _c.step(dt);
    if (!_c.running) _ticker.stop();
  }

  void _play() {
    _c.play();
    _last = Duration.zero;
    if (_ticker.isActive) _ticker.stop();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final t = _c.trial;
        final s = t.distanceM * _c.progress;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 48,
              child: LayoutBuilder(
                builder: (context, box) {
                  const carW = 40.0;
                  final x = (box.maxWidth - carW) * _c.progress;
                  return Stack(
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 8,
                        child: Container(height: 4, color: Colors.grey),
                      ),
                      Positioned(
                        key: const Key('obs-sim-car'),
                        left: x,
                        bottom: 12,
                        child: Container(
                          width: carW,
                          height: 20,
                          color: const Color(0xFFFFB31A),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            Text(
              key: const Key('obs-sim-readout'),
              '已用时 ${_c.elapsedS.toStringAsFixed(1)} s / ${t.timeS} s，'
              '已走 ${s.toStringAsFixed(2)} m / ${t.distanceM} m',
            ),
            TextButton(
              key: const Key('obs-sim-play'),
              onPressed: _play,
              child: Text(_c.finished ? '再播放一次' : '播放模拟'),
            ),
          ],
        );
      },
    );
  }
}
