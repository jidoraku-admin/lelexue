// 第六章「测小石块的密度」（PH-IN-110 复验修正）：先拖拽排好测量步骤，再读天平和量筒的读数，
// 算体积、算密度、查表认物质。数据来自 densitylab-ch06.json；不计时，答错不扣分。
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/drag_build_view.dart';
import 'package:shared/widgets/widgets.dart';

import '../build_button_theme.dart';
import '../core/physics_assets.dart';
import '../feedback_entry.dart';
import '../physics_settlement.dart';

class DensityStep {
  const DensityStep(this.id, this.label, this.why);
  final String id;
  final String label;
  final String why;
}

class DensityQuestion {
  const DensityQuestion(this.q, this.options, this.answer, this.why);
  final String q;
  final List<String> options;
  final int answer;
  final String why;
}

class DensityLabData {
  DensityLabData._(this.title, this.intro, this.texts, this.steps, this.m, this.v1, this.v2, this.max, this.questions, this.learn);

  final String title;
  final String intro;
  final Map<String, dynamic> texts;
  final List<DensityStep> steps;
  final int m, v1, v2, max;
  final List<DensityQuestion> questions;
  final String learn;

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key] as String;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }

  factory DensityLabData.parse(String source) {
    final j = jsonDecode(source) as Map<String, dynamic>;
    final steps = [
      for (final s in (j['steps'] as List).cast<Map<String, dynamic>>())
        DensityStep(s['id'] as String, s['label'] as String, s['why'] as String),
    ];
    final me = j['measure'] as Map<String, dynamic>;
    final qs = [
      for (final q in (j['questions'] as List).cast<Map<String, dynamic>>())
        DensityQuestion(
          q['q'] as String,
          (q['options'] as List).cast<String>(),
          (q['answer'] as num).toInt(),
          q['why'] as String,
        ),
    ];
    for (final q in qs) {
      if (q.answer < 0 || q.answer >= q.options.length) {
        throw FormatException('答案下标超出选项：${q.q}');
      }
    }
    final v1 = (me['v1'] as num).toInt(), v2 = (me['v2'] as num).toInt();
    final max = (me['max'] as num).toInt();
    if (steps.isEmpty || qs.isEmpty || v2 <= v1 || v2 > max) {
      throw const FormatException('密度实验数据不合理');
    }
    return DensityLabData._(
      j['title'] as String,
      j['intro'] as String,
      j['texts'] as Map<String, dynamic>,
      steps,
      (me['m'] as num).toInt(),
      v1,
      v2,
      max,
      qs,
      j['learn'] as String,
    );
  }

  /// 步骤 i 的槽位 id 与部件 id 相同：放对就是这一步。
  DragBuildConfig toConfig() => DragBuildConfig(
    onAnswer: (_) {},
    id: 'density-lab-order',
    layout: BuildLayout.free,
    slots: [
      for (var i = 0; i < steps.length; i++)
        DragSlot(
          id: steps[i].id,
          acceptsKind: {'step'},
          x: (i % 2) * 160.0,
          y: (i ~/ 2) * 104.0,
          w: 150,
          h: 96,
          label: '第 ${i + 1} 步',
        ),
    ],
    parts: [
      for (final s in steps) DragPart(id: s.id, kind: 'step', label: s.label),
    ],
    judge: (pl) {
      final per = {for (final s in steps) s.id: pl[s.id] == s.id};
      return JudgeResult(correct: per.values.every((v) => v), perSlot: per);
    },
    shuffleSeed: 11,
  );
}

class DensityLabLoader extends StatefulWidget {
  const DensityLabLoader({super.key});

  @override
  State<DensityLabLoader> createState() => _DensityLabLoaderState();
}

class _DensityLabLoaderState extends State<DensityLabLoader> {
  Future<DensityLabData>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= DefaultAssetBundle.of(context)
        .loadString(physicsData('densitylab-ch06.json'))
        .then(DensityLabData.parse);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<DensityLabData>(
    future: _future,
    builder: (context, s) => s.hasData
        ? DensityLabPage(data: s.data!)
        : LessonScaffold(
            subject: 'physics',
            title: '',
            phase: 1,
            onClose: () => Navigator.of(context).maybePop(),
            body: Center(
              child: s.hasError
                  ? const Text('关卡数据读取失败，请稍后再试。')
                  : const CircularProgressIndicator(),
            ),
          ),
  );
}

class DensityLabPage extends StatefulWidget {
  const DensityLabPage({super.key, required this.data});
  final DensityLabData data;

  @override
  State<DensityLabPage> createState() => _DensityLabPageState();
}

class _DensityLabPageState extends State<DensityLabPage> {
  late final DragBuildEngine _engine;
  bool _ordered = false;
  bool _orderedFirstTry = true;
  String? _orderMsg;
  int _q = 0;
  int? _picked;
  bool _wrongOnce = false;
  final List<bool> _results = [];

  DensityLabData get _d => widget.data;
  bool get _finished => _ordered && _q >= _d.questions.length;

  @override
  void initState() {
    super.initState();
    _engine = DragBuildEngine()..start(_d.toConfig());
  }

  @override
  void dispose() {
    _engine.dispose();
    super.dispose();
  }

  void _onSubmitted(BuildResult r) {
    if (r.completed) {
      setState(() {
        _ordered = true;
        _results.add(_orderedFirstTry);
        _orderMsg = null;
      });
      return;
    }
    _orderedFirstTry = false;
    final pl = _engine.placements;
    final missing = _d.steps.any((s) => pl[s.id] == null);
    if (missing) {
      setState(() => _orderMsg = _d.text('orderNeedAll'));
      return;
    }
    // 第一个放错的位置：说明「这一步应该是什么、为什么」。
    for (var i = 0; i < _d.steps.length; i++) {
      final s = _d.steps[i];
      if (pl[s.id] != s.id) {
        setState(
          () => _orderMsg = _d.text('orderWrong', {'n': i + 1, 'why': s.why}),
        );
        return;
      }
    }
  }

  void _next() => setState(() {
    _q++;
    _picked = null;
    _wrongOnce = false;
  });

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'physics',
      title: _d.title,
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch06_density_basket',
        kind: FeedbackTargetKind.game,
        unit: 'u6',
      ),
      body: _finished ? _summary() : (_ordered ? _read() : _order()),
    );
  }

  Widget _summary() => PhysicsSettlement(
    key: const Key('densitylab-settlement'),
    results: List.of(_results),
    summaryLine: _d.text('summary', {
      'correct': _results.where((x) => x).length,
      'total': _results.length,
    }),
    learned: [SettlementLearnedItem(title: _d.title, explanation: _d.learn)],
    onNext: () => Navigator.of(context).maybePop(),
    onBackToLesson: () => Navigator.of(context).maybePop(),
  );

  Widget _order() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text(_d.intro),
      const SizedBox(height: 8),
      Text(_d.text('stageOrder'), style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      Text(_d.text('orderHint')),
      const SizedBox(height: 8),
      BuildButtonTheme(
        child: DragBuildView(
          engine: _engine,
          onSubmitted: _onSubmitted,
          fixedSlotHeight: true, // 长步骤缩小，不撑高压住下一格（实测 360/1905 都曾互相压住）
          // 手机上步骤托盘与第 1 格可能隔着一屏：写明点选办法，免得边拖边滚。
          tapHint: '手机上不用拖：先点一个步骤，再点要放的格子，就能放进去。',
        ),
      ),
      if (_orderMsg != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _orderMsg!,
            key: const Key('densitylab-order-msg'),
            style: const TextStyle(color: Color(0xFFC62828)),
          ),
        ),
    ],
  );

  Widget _read() {
    final q = _d.questions[_q];
    final picked = _picked;
    final last = _q + 1 == _d.questions.length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(_d.text('orderDone'), style: const TextStyle(color: Color(0xFF2E7D32))),
        const SizedBox(height: 4),
        Text(_d.text('stageRead'), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(_d.text('readIntro', {'m': _d.m, 'v1': _d.v1, 'v2': _d.v2})),
        const SizedBox(height: 8),
        Container(
          key: const Key('densitylab-cylinders'),
          height: 190,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F6FA),
            borderRadius: BorderRadius.circular(12),
          ),
          child: CustomPaint(
            painter: CylinderPairPainter(
              v1: _d.v1,
              v2: _d.v2,
              max: _d.max,
              beforeLabel: _d.text('cylBefore'),
              afterLabel: _d.text('cylAfter'),
            ),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '${_d.text('qProgress', {'n': _q + 1, 'total': _d.questions.length})}　${q.q}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < q.options.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: ChoiceTile(
              key: ValueKey('densitylab-opt-$i'),
              subject: 'physics',
              label: q.options[i],
              state: picked == null
                  ? ChoiceState.normal
                  : (picked == q.answer && i == q.answer
                        ? ChoiceState.correct
                        : (i == picked ? ChoiceState.selected : ChoiceState.normal)),
              onTap: picked == q.answer ? null : () => _pick(i),
            ),
          ),
        if (picked != null)
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Text(
              _d.text(picked == q.answer ? 'right' : 'wrong', {'why': q.why}),
              key: const Key('densitylab-feedback'),
              style: TextStyle(
                color: picked == q.answer
                    ? const Color(0xFF2E7D32)
                    : const Color(0xFFC62828),
              ),
            ),
          ),
        if (picked == q.answer)
          LxButton.primary(
            key: const Key('densitylab-next'),
            onPressed: _next,
            label: last ? _d.text('toSettle') : _d.text('next'),
          ),
      ],
    );
  }

  /// 答错后可以再选，直到选对才出现「下一题」。
  void _pick(int i) {
    final q = _d.questions[_q];
    setState(() {
      if (i == q.answer) {
        if (!_wrongOnce) _results.add(true);
        _picked = i;
      } else {
        if (!_wrongOnce) _results.add(false);
        _wrongOnce = true;
        _picked = i;
      }
    });
  }
}

/// 两个量筒并排：放入石块前、后的水面，刻度每 10 mL 一格并标数字。
class CylinderPairPainter extends CustomPainter {
  CylinderPairPainter({
    required this.v1,
    required this.v2,
    required this.max,
    required this.beforeLabel,
    required this.afterLabel,
  });

  final int v1, v2, max;
  final String beforeLabel, afterLabel;

  void _text(Canvas c, String s, Offset at, {double size = 12, bool center = true}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontFamily: LxTheme.fontFamily, color: const Color(0xFF263238), fontSize: size, fontWeight: FontWeight.w600)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, center ? at - Offset(tp.width / 2, 0) : at);
  }

  void _cyl(Canvas canvas, double cx, double top, double bottom, int v, String label, {bool stone = false}) {
    const halfW = 24.0;
    double yOf(num t) => bottom - t / max * (bottom - top);
    final glass = RRect.fromLTRBR(cx - halfW, top, cx + halfW, bottom, const Radius.circular(6));
    canvas.drawRRect(glass, Paint()..color = Colors.white);
    canvas.drawRect(
      Rect.fromLTRB(cx - halfW + 1, yOf(v), cx + halfW - 1, bottom - 1),
      Paint()..color = const Color(0xAA42A5F5),
    );
    if (stone) {
      canvas.drawCircle(Offset(cx, bottom - 12), 9, Paint()..color = const Color(0xFF8D6E63));
    }
    canvas.drawRRect(
      glass,
      Paint()
        ..color = const Color(0xFF607D8B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final tick = Paint()
      ..color = const Color(0xFF455A64)
      ..strokeWidth = 1.2;
    for (var t = 0; t <= max; t += 10) {
      final y = yOf(t);
      canvas.drawLine(Offset(cx + halfW - 12, y), Offset(cx + halfW, y), tick);
      _text(canvas, '$t', Offset(cx + halfW + 4, y - 7), center: false);
    }
    // 读数线：水面处的红色短线。
    canvas.drawLine(
      Offset(cx - halfW - 8, yOf(v)),
      Offset(cx - halfW, yOf(v)),
      Paint()
        ..color = const Color(0xFFE53935)
        ..strokeWidth = 2.5,
    );
    _text(canvas, label, Offset(cx, bottom + 6));
  }

  @override
  void paint(Canvas canvas, Size size) {
    const top = 12.0;
    final bottom = size.height - 30;
    _cyl(canvas, size.width * 0.28, top, bottom, v1, beforeLabel);
    _cyl(canvas, size.width * 0.72, top, bottom, v2, afterLabel, stone: true);
  }

  @override
  bool shouldRepaint(CylinderPairPainter old) =>
      old.v1 != v1 || old.v2 != v2 || old.max != max;
}
