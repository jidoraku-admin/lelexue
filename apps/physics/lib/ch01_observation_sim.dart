import 'dart:math' as math;
// 第一章观测关模拟部分（PH-111-b）：调节条件后，小车按该档位的平均速度跑完固定路程。
// 依据：决定 0023 第 1、4、5 条——学科只经 S-12 封装（AnimationService）按资源键调用，
// 不直接依赖 flame；Flame 场景由共通登记，未登记或加载失败时自动回退到本文件的 widget 实现。
// 模拟的路程与用时全部取自 PH-111-c 的数据，不写常量。
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';
import 'package:shared/widgets/widgets.dart';

import 'ch01_observation.dart';

/// 观测关模拟的资源键。
final AnimationKey kObservationSimKey = AnimationKey(
  'physics.ch01.observation_sim',
);

/// 创建物理学科的动画服务：只登记键；引擎后端（Flame）由共通在应用启动时传入。
DefaultAnimationService buildPhysicsAnimationService({
  List<AnimationBackend> backends = const [],
}) {
  final service = DefaultAnimationService(backends: backends);
  service.register(kObservationSimKey, AnimationKind.simulation);
  return service;
}

/// 纯逻辑：小车在 [trial] 档位下匀速通过路程，时间按数据（真实秒数）推进。
class ObservationSimModel {
  ObservationSimModel(this.trial);

  final ObservationTrial trial;
  double elapsedS = 0;

  bool get finished => elapsedS >= trial.timeS;

  /// 已走路程占全程的比例，0..1。
  double get progress => (elapsedS / trial.timeS).clamp(0.0, 1.0).toDouble();

  /// 当前位置（m）= 平均速度 × 已用时间，不超过全程。
  double get positionM => progress * trial.distanceM;

  void step(double dt) {
    if (finished || dt <= 0) return;
    elapsedS = (elapsedS + dt).clamp(0.0, trial.timeS).toDouble();
  }

  void reset() => elapsedS = 0;

  /// 直接到终点（系统要求减少动画时使用）。
  void finish() => elapsedS = trial.timeS;
}

/// 模拟视图：用户点「播放模拟」才运行；档位变化时回到起点。
/// 系统开启「减少动画」时不播放过程，直接显示终点与用时。
class ObservationSimView extends StatefulWidget {
  const ObservationSimView({
    super.key,
    required this.trial,
    required this.service,
    required this.ui,
    this.onPlayed,
  });

  final ObservationTrial trial;

  /// 学生点「放小车」时回调（PH-IN-163：自己放小车，才算观察过这一档）。
  final VoidCallback? onPlayed;

  /// 固定文案，来自 ch01_observation.json 的 ui 块（PH-IN-24）。
  final Map<String, dynamic> ui;
  final AnimationService service;

  @override
  State<ObservationSimView> createState() => _ObservationSimViewState();
}

class _ObservationSimViewState extends State<ObservationSimView>
    with SingleTickerProviderStateMixin {
  late ObservationSimModel _model;
  late final Ticker _ticker;
  AnimationHandle? _handle;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _model = ObservationSimModel(widget.trial);
    _ticker = createTicker(_onTick);
  }

  @override
  void didUpdateWidget(ObservationSimView old) {
    super.didUpdateWidget(old);
    if (old.trial.level != widget.trial.level) {
      _stop();
      _model = ObservationSimModel(widget.trial);
    }
  }

  void _onTick(Duration now) {
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    setState(() => _model.step(dt));
    if (_model.finished) _stop();
  }

  void _stop() {
    if (_ticker.isActive) _ticker.stop();
    _handle?.dispose();
    _handle = null;
  }

  void _play() {
    widget.onPlayed?.call();
    _stop();
    _model.reset();
    if (MediaQuery.of(context).disableAnimations) {
      setState(_model.finish);
      return;
    }
    if (widget.service.isAvailable(kObservationSimKey)) {
      _handle = widget.service.create(kObservationSimKey)..play();
    }
    _last = Duration.zero;
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _handle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.trial;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, c) {
            // PH-IN-81 ⑨：画斜面，小车贴着斜面下滑；档位越高斜面越陡（只为直观，不影响数据）。
            const carW = 28.0, carH = 14.0, trackH = 84.0, base = 6.0;
            final w = c.maxWidth;
            final deg = (8.0 + 5.0 * (t.level - 1)).clamp(8.0, 30.0).toDouble();
            final rise = (w * math.tan(deg * math.pi / 180)).clamp(10.0, trackH - base - carH - 4);
            final yEnd = trackH - base;
            final yStart = yEnd - rise;
            final ang = math.atan2(rise, w);
            final p = _model.progress;
            final cx = carW / 2 + (w - carW) * p;
            final cy = yStart + (yEnd - yStart) * (cx / w) - carH / 2 - 1;
            return SizedBox(
              key: const Key('obs-sim-track'),
              height: trackH,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      key: const Key('obs-sim-incline'),
                      painter: _InclinePainter(yStart: yStart, yEnd: yEnd),
                    ),
                  ),
                  Positioned(
                    left: cx - carW / 2,
                    top: cy - carH / 2,
                    child: Transform.rotate(
                      angle: ang,
                      child: Container(
                        key: const Key('obs-sim-car'),
                        width: carW,
                        height: carH,
                        decoration: BoxDecoration(
                          color: LxColors.sun,
                          border: Border.all(color: LxColors.outline, width: 1.5),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        Text(
          key: const Key('obs-sim-readout'),
          (widget.ui['simReadoutTemplate'] as String)
              .replaceAll('{elapsed}', _model.elapsedS.toStringAsFixed(1))
              .replaceAll('{time}', '${t.timeS}')
              .replaceAll('{position}', _model.positionM.toStringAsFixed(1))
              .replaceAll('{distance}', '${t.distanceM}'),
        ),
        LxButton.secondary(
          key: const Key('obs-sim-play'),
          onPressed: _play,
          label: widget.ui['simPlay'] as String,
        ),
      ],
    );
  }
}

/// 斜面：三角形坡体 + 斜线 + 起点旗杆，终点在右下。
class _InclinePainter extends CustomPainter {
  _InclinePainter({required this.yStart, required this.yEnd});
  final double yStart, yEnd;

  @override
  void paint(Canvas canvas, Size size) {
    final body = Path()
      ..moveTo(0, yStart)
      ..lineTo(size.width, yEnd)
      ..lineTo(0, yEnd)
      ..close();
    canvas.drawPath(body, Paint()..color = LxColors.outline.withValues(alpha: 0.25));
    canvas.drawLine(
      Offset(0, yStart),
      Offset(size.width, yEnd),
      Paint()
        ..color = LxColors.outline
        ..strokeWidth = 3,
    );
    canvas.drawLine(
      Offset(0, yEnd),
      Offset(size.width, yEnd),
      Paint()
        ..color = LxColors.outline
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_InclinePainter o) => o.yStart != yStart || o.yEnd != yEnd;
}
