// 第一章 P3「判断匀速与变速」页面：展示路程-时间数据，学生选择匀速或变速，用 uniform_motion.dart 判题。
// 页面文案（PH-IN-24）在 assets/pep/g8a/data/ch01_p3_uniform_page.json，本文件不含中文文案。
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'physics_settlement.dart';

import 'feedback_entry.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/widgets/widgets.dart';

import 'core/catalog.dart';
import 'core/physics_assets.dart';

import 'concept/concept_player.dart';
import 'story/story_data.dart';
import 'core/slice_progress.dart';
import 'core/uniform_motion.dart';
import 'mastery/mastery_settlement.dart';
import 'p3_uniform_questions.dart';

/// P3 页面文案键。
const p3PageTextKeys = [
  'pageTitle',
  'conceptOpen',
  'progress',
  'uniform',
  'variable',
  'feedbackCorrect',
  'feedbackWrong',
  'next',
  'finish',
  'summary',
  'passed',
  'failed',
  'back',
  'tableTime',
  'tableDistance',
  'measureHint',
  'measureSeg',
  'measureDone',
];

class P3PageData {
  const P3PageData(this.texts);
  final Map<String, String> texts;

  /// 取文案并代入占位符（花括号包名字）。
  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

P3PageData parseP3PageData(String source) {
  final root = jsonDecode(source);
  final raw = root is Map ? root['texts'] : null;
  if (raw is! Map) throw const FormatException('ch01_p3_uniform_page：缺少 texts');
  final texts = {
    for (final e in raw.entries)
      if (e.value is String) e.key as String: e.value as String,
  };
  for (final k in p3PageTextKeys) {
    if ((texts[k] ?? '').isEmpty) {
      throw FormatException('ch01_p3_uniform_page：texts 缺少 $k');
    }
  }
  return P3PageData(texts);
}

class P3UniformPage extends StatefulWidget {
  const P3UniformPage({super.key, required this.questions, this.source});

  final List<UniformQuestion> questions;

  /// 测试可直接注入文案 JSON；为空则读取资源文件。
  final String? source;

  @override
  State<P3UniformPage> createState() => _P3UniformPageState();
}

class _P3UniformPageState extends State<P3UniformPage> {
  final List<bool> _results = [];
  int _index = 0;
  MotionKind? _chosen;
  MotionKind? _guess;
  final Set<int> _measured = {};
  P3PageData? _data;
  Object? _error;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _data = parseP3PageData(widget.source!);
    } else {
      loadPhysicsString(physicsData('ch01_p3_uniform_page.json'))
          .then((s) {
            if (mounted) setState(() => _data = parseP3PageData(s));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  bool get _finished => _index >= widget.questions.length;
  bool get _answered => _chosen != null;
  bool get _allMeasured =>
      !_finished &&
      _measured.length >= widget.questions[_index].cumulativeM.length - 1;

  void _choose(MotionKind kind) {
    if (_answered) return;
    setState(() {
      _chosen = kind;
      _results.add(widget.questions[_index].judge(kind));
    });
  }

  // K5 匀速与变速概念动画（PH-103-d）：弹层可选观看，跳过或播完都不影响进度。
  Future<void> _openConcept() async {
    final segment = await loadConceptOrNull('K5');
    if (segment == null || !mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConceptPlayer(
          segment: segment,
          animationKey: k5AnimationKey,
          service: k5ServiceFor(),
          onFinished: (_) => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  void _next() {
    setState(() {
      _index++;
      _chosen = null;
      _guess = null;
      _measured.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    if (d == null) {
      return LessonScaffold(
        subject: 'physics',
        title: '',
        phase: 2,
        onClose: () => Navigator.of(context).maybePop(),
        body: Center(
          child: _error != null
              ? Text('$_error', key: const Key('p3-error'))
              : const CircularProgressIndicator(),
        ),
      );
    }
    return LessonScaffold(
      subject: 'physics',
      title: d.text('pageTitle', {
        'unit': PhysicsCatalog.current.unit(1).title,
      }),
      phase: 2,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'p3_uniform',
        kind: FeedbackTargetKind.game,
        unit: 'u1',
      ),
      trailing: LxIconButton(
        key: const Key('concept-k5-open'),
        onPressed: _openConcept,
        icon: Icons.play_circle_rounded,
        tooltip: d.text('conceptOpen'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _finished ? _buildSummary(d) : _buildQuestion(context, d),
      ),
    );
  }

  /// 反馈按本题讲解给出，避免变速题答对却显示「相同时间内路程相等」。
  String _feedbackText(P3PageData d, UniformQuestion q, bool correct) {
    final e = q.explanation;
    if (e.isEmpty) return d.text(correct ? 'feedbackCorrect' : 'feedbackWrong');
    return correct ? '回答正确。灯灯：「$e」' : '灯灯：「你觉得是哪里不一样？比较相同时间内走的路程，每段是否一样。$e」';
  }

  /// 先猜后量的对照：猜对说「和你猜的一样」，猜错说「和你猜的不同，数据才是依据」。
  String _guessNote(P3PageData d, UniformQuestion q) {
    final g = _guess;
    if (g == null || d.texts['guessSame'] == null) return '';
    return ' ${d.text(q.judge(g) ? 'guessSame' : 'guessDiff')}';
  }

  Widget _buildQuestion(BuildContext context, P3PageData d) {
    final q = widget.questions[_index];
    final chosen = _chosen;
    final correct = chosen != null && q.judge(chosen);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            d.text('progress', {
              'n': _index + 1,
              'total': widget.questions.length,
            }),
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Text(q.prompt, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          _DataTable(question: q, data: d),
          const SizedBox(height: 12),
          SizedBox(
            height: 140,
            child: CustomPaint(
              key: const Key('p3-st-chart'),
              painter: StChartPainter(
                question: q,
                plotted: {0, ..._measured},
                axisColor: LxColors.outline,
                lineColor: Theme.of(context).colorScheme.primary,
              ),
              size: Size.infinite,
            ),
          ),
          const SizedBox(height: 12),
          if (d.texts['guessHint'] != null) ...[
            // 先猜后量（PH-IN-175）：猜测不计分，量完再对照，猜错也不扣。
            Text(d.texts['guessHint']!),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final k in MotionKind.values)
                  LxButton.secondary(
                    key: Key('p3-guess-${k.name}'),
                    expand: false,
                    onPressed: _guess != null || _answered
                        ? null
                        : () => setState(() => _guess = k),
                    label: d.text(
                      k == MotionKind.uniform ? 'uniform' : 'variable',
                    ),
                  ),
              ],
            ),
            if (_guess != null)
              Text(
                d.text('guessMade', {
                  'g': d.text(
                    _guess == MotionKind.uniform ? 'uniform' : 'variable',
                  ),
                }),
                key: const Key('p3-guess-made'),
              ),
            const SizedBox(height: 12),
          ],
          Text(
            d.text(_allMeasured ? 'measureDone' : 'measureHint'),
            key: const Key('p3-measure-hint'),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 1; i < q.cumulativeM.length; i++)
                _measured.contains(i)
                    ? Chip(
                        key: Key('p3-seg-$i'),
                        label: Text(
                          d.text('measureSeg', {
                            'i': i,
                            'ds': _fmt(q.cumulativeM[i] - q.cumulativeM[i - 1]),
                          }),
                        ),
                      )
                    : LxButton.secondary(
                        key: Key('p3-seg-$i'),
                        expand: false,
                        onPressed: () => setState(() => _measured.add(i)),
                        label: '第 $i 段',
                      ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: LxButton.secondary(
                  key: const Key('p3-uniform'),
                  onPressed: _answered || !_allMeasured
                      ? null
                      : () => _choose(MotionKind.uniform),
                  label: d.text('uniform'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LxButton.secondary(
                  key: const Key('p3-variable'),
                  onPressed: _answered || !_allMeasured
                      ? null
                      : () => _choose(MotionKind.variable),
                  label: d.text('variable'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (chosen != null)
            Text(
              _feedbackText(d, q, correct) + _guessNote(d, q),
              key: const Key('p3-feedback'),
              style: TextStyle(
                color: correct ? LxColors.correct : LxColors.error,
              ),
            ),
          const SizedBox(height: 16),
          if (_answered)
            LxButton.primary(
              key: const Key('p3-next'),
              onPressed: _next,
              label: d.text(
                _index + 1 >= widget.questions.length ? 'finish' : 'next',
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSummary(P3PageData d) {
    final correct = _results.where((r) => r).length;
    final passed = passesSliceLevel(correct: correct, total: _results.length);
    return PhysicsSettlement(
      results: _results,
      summaryLine:
          '${d.text('summary', {'correct': correct, 'total': _results.length})} '
          '${d.text(passed ? 'passed' : 'failed')}',
      learned: [
        const SettlementLearnedItem(
          title: '匀速运动',
          explanation: '相同时间内走过的路程相等，速度不变，就是匀速运动；路程和时间的比值就是速度。',
        ),
        SettlementLearnedItem(
          title: '这一局的要点',
          explanation: settlementText(
            kind: MasteryKind.recognition,
            results: _results,
          ),
        ),
      ],
      nextLabel: '下一步',
      onNext: () => Navigator.of(context).maybePop(passed),
    );
  }
}

/// 取位显示：最多两位小数，去掉多余的 0（0.7999999999999999 → 0.8）。
String _fmt(double v) {
  final t = v.toStringAsFixed(2);
  return t.contains('.') ? t.replaceFirst(RegExp(r'\.?0+$'), '') : t;
}

/// 路程-时间数据表：第一行时间，第二行累计路程。
class _DataTable extends StatelessWidget {
  const _DataTable({required this.question, required this.data});

  final UniformQuestion question;
  final P3PageData data;

  @override
  Widget build(BuildContext context) {
    final q = question;
    final n = q.cumulativeM.length;
    final fmt = _fmt;
    return Table(
      border: TableBorder.all(color: LxColors.outline),
      defaultColumnWidth: const IntrinsicColumnWidth(),
      children: [
        TableRow(
          children: [
            Padding(
              padding: const EdgeInsets.all(6),
              child: Text(data.text('tableTime')),
            ),
            for (var i = 0; i < n; i++)
              Padding(
                padding: const EdgeInsets.all(6),
                child: Text(fmt(q.timeAt(i))),
              ),
          ],
        ),
        TableRow(
          children: [
            Padding(
              padding: const EdgeInsets.all(6),
              child: Text(data.text('tableDistance')),
            ),
            for (var i = 0; i < n; i++)
              Padding(
                padding: const EdgeInsets.all(6),
                child: Text(fmt(q.cumulativeM[i])),
              ),
          ],
        ),
      ],
    );
  }
}

/// s-t 图：每测完一段，就在图上描出对应时间点并连线（PH-IN-81 ⑤：看图判断匀速或变速）。
class StChartPainter extends CustomPainter {
  StChartPainter({
    required this.question,
    required this.plotted,
    required this.axisColor,
    required this.lineColor,
  });

  final UniformQuestion question;

  /// 已描出的数据点下标（0 为起点）。
  final Set<int> plotted;
  final Color axisColor;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 12.0;
    final q = question;
    final n = q.cumulativeM.length;
    final maxT = q.timeAt(n - 1);
    final maxS = q.cumulativeM.last;
    final axis = Paint()
      ..color = axisColor
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(pad, pad), Offset(pad, size.height - pad), axis);
    canvas.drawLine(
      Offset(pad, size.height - pad),
      Offset(size.width - pad, size.height - pad),
      axis,
    );
    Offset at(int i) => Offset(
      pad + (size.width - 2 * pad) * (maxT == 0 ? 0 : q.timeAt(i) / maxT),
      size.height -
          pad -
          (size.height - 2 * pad) *
              (maxS == 0
                  ? 0
                  : (q.cumulativeM[i] - q.cumulativeM.first) /
                        (maxS - q.cumulativeM.first == 0
                            ? 1
                            : maxS - q.cumulativeM.first)),
    );
    final line = Paint()
      ..color = lineColor
      ..strokeWidth = 2;
    final dot = Paint()..color = lineColor;
    for (var i = 0; i < n; i++) {
      if (!plotted.contains(i)) continue;
      if (i > 0 && plotted.contains(i - 1)) {
        canvas.drawLine(at(i - 1), at(i), line);
      }
      canvas.drawCircle(at(i), 4, dot);
    }
  }

  @override
  bool shouldRepaint(StChartPainter old) =>
      old.plotted.length != plotted.length || old.question != question;
}
