// 第一章 P4「选择参照物」页面：学生选择选项，用 FrameQuestion.judge 判题。
// 页面文案（PH-IN-24）在 assets/pep/g8a/data/ch01_p4_frame_page.json，本文件不含中文文案。
import 'dart:convert';

import 'core/catalog.dart';
import 'core/physics_assets.dart';

import 'package:material_ui/material_ui.dart';

import 'physics_settlement.dart';
import 'feedback_entry.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/widgets/widgets.dart';

import 'concept/concept_player.dart';
import 'story/story_data.dart';
import 'core/slice_progress.dart';

import 'mastery/mastery_settlement.dart';
import 'p4_frame_questions.dart';

/// P4 页面文案键。
const p4PageTextKeys = [
  'pageTitle',
  'conceptOpen',
  'progress',
  'feedbackCorrect',
  'feedbackWrong',
  'next',
  'finish',
  'summary',
  'passed',
  'failed',
  'back',
];

class P4PageData {
  const P4PageData(this.texts);
  final Map<String, String> texts;

  /// 取文案并代入占位符（花括号包名字）。
  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

P4PageData parseP4PageData(String source) {
  final root = jsonDecode(source);
  final raw = root is Map ? root['texts'] : null;
  if (raw is! Map) throw const FormatException('ch01_p4_frame_page：缺少 texts');
  final texts = {
    for (final e in raw.entries)
      if (e.value is String) e.key as String: e.value as String,
  };
  for (final k in p4PageTextKeys) {
    if ((texts[k] ?? '').isEmpty) {
      throw FormatException('ch01_p4_frame_page：texts 缺少 $k');
    }
  }
  return P4PageData(texts);
}

class P4FramePage extends StatefulWidget {
  const P4FramePage({super.key, required this.questions, this.source});

  final List<FrameQuestion> questions;

  /// 测试可直接注入文案 JSON；为空则读取资源文件。
  final String? source;

  @override
  State<P4FramePage> createState() => _P4FramePageState();
}

class _P4FramePageState extends State<P4FramePage> {
  final List<bool> _results = [];
  int _index = 0;
  int? _chosen;
  P4PageData? _data;
  Object? _error;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _data = parseP4PageData(widget.source!);
    } else {
      loadPhysicsString(physicsData('ch01_p4_frame_page.json'))
          .then((s) {
            if (mounted) setState(() => _data = parseP4PageData(s));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  bool get _finished => _index >= widget.questions.length;
  bool get _answered => _chosen != null;

  void _choose(int i) {
    if (_answered) return;
    setState(() {
      _chosen = i;
      _results.add(widget.questions[_index].judge(i));
    });
  }

  // K3 参照物概念动画（PH-104-d）：弹层可选观看，跳过或播完都不影响进度。
  Future<void> _openConcept() async {
    final segment = await loadConceptOrNull('K3');
    if (segment == null || !mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConceptPlayer(
          segment: segment,
          animationKey: k3AnimationKey,
          service: k3ServiceFor(),
          onFinished: (_) => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  void _next() {
    setState(() {
      _index++;
      _chosen = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    if (d == null) {
      return LessonScaffold(
        subject: 'physics',
        title: '',
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: Center(
          child: _error != null
              ? Text('$_error', key: const Key('p4-error'))
              : const CircularProgressIndicator(),
        ),
      );
    }
    return LessonScaffold(
      subject: 'physics',
      title: d.text('pageTitle', {
        'unit': PhysicsCatalog.current.unit(1).title,
      }),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'p4_frame',
        kind: FeedbackTargetKind.game,
        unit: 'u1',
      ),
      trailing: LxIconButton(
        key: const Key('concept-k3-open'),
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

  Widget _buildQuestion(BuildContext context, P4PageData d) {
    final q = widget.questions[_index];
    final chosen = _chosen;
    final correct = chosen != null && q.judge(chosen);
    return Column(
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
        for (var i = 0; i < q.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: LxButton.secondary(
              key: Key('p4-option-$i'),
              onPressed: _answered ? null : () => _choose(i),
              label: q.options[i],
            ),
          ),
        const SizedBox(height: 4),
        if (chosen != null)
          Text(
            d.text(correct ? 'feedbackCorrect' : 'feedbackWrong'),
            style: TextStyle(
              color: correct ? LxColors.correct : LxColors.error,
            ),
          ),
        const Spacer(),
        if (_answered)
          LxButton.primary(
            onPressed: _next,
            label: d.text(
              _index + 1 >= widget.questions.length ? 'finish' : 'next',
            ),
          ),
      ],
    );
  }

  Widget _buildSummary(P4PageData d) {
    final correct = _results.where((r) => r).length;
    final passed = passesSliceLevel(correct: correct, total: _results.length);
    return PhysicsSettlement(
      results: _results,
      summaryLine:
          '${d.text('summary', {'correct': correct, 'total': _results.length})} '
          '${d.text(passed ? 'passed' : 'failed')}',
      learned: [
        const SettlementLearnedItem(
          title: '参照物',
          explanation: '判断运动还是静止要先选参照物：位置相对参照物不变就是静止，变化就是运动，参照物不同结论可以不同。',
        ),
        SettlementLearnedItem(
          title: '这一局练了什么',
          explanation: settlementText(
            kind: MasteryKind.recognition,
            results: _results,
          ),
        ),
      ],
      nextLabel: d.text('back'),
      onNext: () => Navigator.of(context).maybePop(passed),
    );
  }
}
