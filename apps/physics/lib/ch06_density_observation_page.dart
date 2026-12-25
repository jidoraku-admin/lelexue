// 第六章「测量液体和固体的密度」观测关整关流程（PH-603）：
// 先做预测小题（提交后不可更改），再逐题排序测量步骤，全对后对照读数，最后结算。
// 答错不扣经验，无计时。
import 'dart:math' as math;
import 'core/common_texts.dart';
import 'core/physics_assets.dart';

import 'package:material_ui/material_ui.dart';

import 'core/catalog.dart';

import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';
import 'physics_settlement.dart';

import 'ch06_density_observation.dart';

class Ch06DensityObservationPage extends StatefulWidget {
  const Ch06DensityObservationPage({super.key, this.source, this.onAnswer});

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  /// 每次提交排序后上报（GameAnswer，itemId 为题目 id）。
  final AnswerReporter? onAnswer;

  @override
  State<Ch06DensityObservationPage> createState() =>
      _Ch06DensityObservationPageState();
}

class _Ch06DensityObservationPageState
    extends State<Ch06DensityObservationPage> {
  String get _title => _data == null
      ? PhysicsCatalog.current.unit(6).title
      : _data!.text('pageTitle');
  DensityData? _data;
  Object? _error;
  int _step = 0; // 0..predictions-1 预测；其后每题一个排序步骤；最后结算
  int? _picked;
  final List<bool> _predResults = [];
  SortEngine? _engine;
  bool _sortDone = false;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _data = parseDensityData(widget.source!);
    } else {
      loadPhysicsString(physicsData('ch06-observation-density.json'))
          .then((s) {
            if (mounted) setState(() => _data = parseDensityData(s));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _startSort(DensitySort s) {
    final e = SortEngine();
    e.start(
      s.toConfig(
        onAnswer: (a) => widget.onAnswer?.call(a),
        onResult: (r) {
          if (r.completed) _sortDone = true;
        },
      ),
    );
    _engine = e;
    _sortDone = false;
  }

  void _next(DensityData d) {
    setState(() {
      _step++;
      _picked = null;
      _engine = null;
      _sortDone = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return LessonScaffold(
        subject: 'physics',
        title: _title,
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: const Center(child: LevelLoadFailedText()),
      );
    }
    final d = _data;
    if (d == null) {
      return LessonScaffold(
        subject: 'physics',
        title: _title,
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final np = d.predictions.length;
    final children = <Widget>[];
    if (_step < np) {
      final p = d.predictions[_step];
      children.addAll([
        Text(d.text('predPrompt', {'n': _step + 1, 'total': np, 'q': p.q})),
        for (var i = 0; i < p.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ChoiceTile(
              key: Key('dens-opt-$i'),
              subject: 'physics',
              label: p.options[i],
              state: i == _picked ? ChoiceState.selected : ChoiceState.normal,
              onTap: _picked != null ? null : () => setState(() => _picked = i),
            ),
          ),
        if (_picked != null) ...[
          Text(
            p.isCorrect(_picked!)
                ? d.text('predRight')
                : d.text('predWrong', {'answer': p.options[p.answer]}),
          ),
          LxButton.primary(
            key: const Key('dens-pred-next'),
            onPressed: () {
              _predResults.add(p.isCorrect(_picked!));
              _next(d);
            },
            label: d.text('next'),
          ),
        ],
      ]);
    } else if (_step < np + d.sorts.length) {
      final s = d.sorts[_step - np];
      if (_engine == null) _startSort(s);
      children.addAll([
        Text(
          d.text('sortPrompt', {
            'n': _step - np + 1,
            'total': d.sorts.length,
            'stars': '★' * s.stars,
            'story': s.story,
          }),
        ),
        Text(d.text('sortHint')),
        // 实验台示意图：天平与量筒；排完序、对照读数后才出现示数。
        SizedBox(
          height: 172,
          width: double.infinity,
          child: CustomPaint(
            key: const Key('dens-bench'),
            painter: DensityBenchPainter(
              reading: s.reading,
              show: _sortDone,
              ink: Theme.of(context).colorScheme.onSurface,
              accent: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        SortOrderView(
          key: ValueKey('dens-sort-${s.id}'),
          engine: _engine!,
          onSubmitted: (r) {
            if (r.completed) setState(() {});
          },
        ),
        if (_sortDone) ...[
          const SizedBox(height: 8),
          Text(
            d.text('conclusion', {'text': densityConclusion(s, d)}),
            key: const Key('dens-conclusion'),
          ),
          LxButton.primary(
            key: const Key('dens-sort-next'),
            onPressed: () => _next(d),
            label: d.text('continue'),
          ),
        ],
      ]);
    } else {
      children.add(
        PhysicsSettlement(
          key: const Key('ch6d-settlement'),
          results: _predResults,
          summaryLine: d.text('doneScore', {
            'ok': _predResults.where((r) => r).length,
            'total': np,
            'sorts': d.sorts.length,
          }),
          learned: [
            SettlementLearnedItem(
              title: d.text('doneTitle'),
              explanation: d.text('takeaway'),
            ),
          ],
          onNext: () => Navigator.of(context).maybePop(),
          onBackToLesson: () => Navigator.of(context).maybePop(),
        ),
      );
    }
    return LessonScaffold(
      subject: 'physics',
      title: _title,
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch06_density_observation',
        kind: FeedbackTargetKind.game,
        unit: 'u6',
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: children),
    );
  }
}

/// 实验台示意图：左边天平（示数 m），右边量筒（水面 V1，放入后 V2）。
/// 液体测量时天平示数为杯和盐水的质量差，量筒里是液体体积 V。
class DensityBenchPainter extends CustomPainter {
  DensityBenchPainter({
    required this.reading,
    required this.show,
    required this.ink,
    required this.accent,
  });

  final DensityReading reading;
  final bool show;
  final Color ink;
  final Color accent;

  void _text(Canvas c, String t, Offset at, {double size = 11, bool center = true}) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(fontFamily: LxTheme.fontFamily, color: ink, fontSize: size),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, center ? at - Offset(tp.width / 2, tp.height / 2) : at);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    // —— 天平 ——
<<<<<<< HEAD
    // 左盘放被测物，右盘放砝码；还没称出质量时横梁偏向左盘，称出后砝码配平、指针居中。
    final bx = size.width * 0.28;
    final tilt = show ? 0.0 : 0.13; // 弧度，左低右高
    canvas.drawLine(Offset(bx, 40), Offset(bx, 118), line);
    canvas.drawLine(Offset(bx - 40, 118), Offset(bx + 40, 118), line);
    // 指针与刻度盘：指针随横梁偏转，居中表示平衡。
    canvas.drawArc(
      Rect.fromCenter(center: Offset(bx, 96), width: 60, height: 40),
      math.pi * 1.15,
      math.pi * 0.7,
      false,
      Paint()
        ..color = ink.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.drawLine(
      Offset(bx, 96),
      Offset(bx + math.sin(-tilt * 2.2) * 26, 96 - math.cos(tilt * 2.2) * 26),
      Paint()
        ..color = show ? accent : const Color(0xFFD84315)
        ..strokeWidth = 2.5,
    );
    canvas.save();
    canvas.translate(bx, 40);
    canvas.rotate(-tilt);
    canvas.drawLine(const Offset(-55, 0), const Offset(55, 0), line);
    for (final dx in [-55.0, 55.0]) {
      canvas.drawLine(Offset(dx, 0), Offset(dx, 22), line);
      canvas.drawArc(
        Rect.fromCenter(center: Offset(dx, 22), width: 44, height: 18),
=======
    final bx = size.width * 0.28;
    canvas.drawLine(Offset(bx, 40), Offset(bx, 118), line);
    canvas.drawLine(Offset(bx - 40, 118), Offset(bx + 40, 118), line);
    canvas.drawLine(Offset(bx - 55, 40), Offset(bx + 55, 40), line);
    for (final dx in [-55.0, 55.0]) {
      canvas.drawLine(Offset(bx + dx, 40), Offset(bx + dx, 62), line);
      canvas.drawArc(
        Rect.fromCenter(center: Offset(bx + dx, 62), width: 44, height: 18),
>>>>>>> origin/main
        0,
        math.pi,
        false,
        line,
      );
    }
<<<<<<< HEAD
    // 左盘：被测物（石块用圆，液体用杯）。
    if (reading.m != null) {
      canvas.drawCircle(const Offset(-55, 12), 8, Paint()..color = ink.withValues(alpha: 0.7));
    } else {
      canvas.drawRect(
        Rect.fromCenter(center: const Offset(-55, 8), width: 16, height: 20),
        Paint()
          ..color = accent.withValues(alpha: 0.5),
      );
    }
    // 右盘：砝码（称出之后才放上去）。
    if (show) {
      for (var i = 0; i < 3; i++) {
        canvas.drawRect(
          Rect.fromLTWH(46.0 + i * 7, 8, 6, 12),
          Paint()..color = ink.withValues(alpha: 0.75),
        );
      }
    }
    canvas.restore();
=======
>>>>>>> origin/main
    _text(canvas, '天平', Offset(bx, 134));
    final mass = reading.mass;
    _text(
      canvas,
      show ? 'm = ${mass.toStringAsFixed(0)} g' : 'm = ?',
<<<<<<< HEAD
      Offset(bx, 14),
=======
      Offset(bx, 20),
>>>>>>> origin/main
      size: 13,
    );
    // —— 量筒 ——
    final top = reading.v2 != null ? 8.0 : 8.0;
    final bottom = 124.0;
    final maxMl = ((math.max(reading.v ?? 0, reading.v2 ?? 0) / 25).ceil() + 1) * 25.0;
    double y(double ml) => bottom - (bottom - top) * ml / maxMl;
    final cx = size.width * 0.72;
    const w = 46.0;
    final v1 = reading.v1 ?? reading.v ?? 0;
    canvas.drawRect(
      Rect.fromLTRB(cx - w / 2, y(show && reading.v2 != null ? reading.v2! : v1), cx + w / 2, bottom),
      Paint()..color = accent.withValues(alpha: 0.35),
    );
    canvas.drawLine(Offset(cx - w / 2, top), Offset(cx - w / 2, bottom), line);
    canvas.drawLine(Offset(cx + w / 2, top), Offset(cx + w / 2, bottom), line);
    canvas.drawLine(Offset(cx - w / 2, bottom), Offset(cx + w / 2, bottom), line);
    final tick = Paint()
      ..color = ink
      ..strokeWidth = 1;
    for (var ml = 0.0; ml <= maxMl; ml += 5) {
      final major = ml % 25 == 0;
      canvas.drawLine(
        Offset(cx + w / 2, y(ml)),
        Offset(cx + w / 2 - (major ? 12 : 6), y(ml)),
        tick,
      );
      if (major) {
        _text(canvas, '${ml.toInt()}', Offset(cx + w / 2 + 14, y(ml)), size: 10);
      }
    }
    if (show && reading.v2 != null) {
      canvas.drawCircle(Offset(cx, bottom - 8), 8, Paint()..color = ink.withValues(alpha: 0.7));
    }
    _text(canvas, '量筒（mL）', Offset(cx, 142));
    if (show) {
      final label = reading.v2 != null
          ? 'V1 = ${reading.v1!.toStringAsFixed(0)}，V2 = ${reading.v2!.toStringAsFixed(0)}'
          : 'V = ${reading.v!.toStringAsFixed(0)}';
      _text(canvas, label, Offset(cx, 160), size: 11);
    }
  }

  @override
  bool shouldRepaint(DensityBenchPainter old) =>
      old.show != show || old.reading != reading;
}
