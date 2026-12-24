// 第一章 P2「测量小车的平均速度」页面：输入「数值 + 单位」，用 speed_answer.dart 判题。
import 'feedback_entry.dart';

import 'package:shared/feedback/feedback.dart';

import 'core/catalog.dart';

import 'package:material_ui/material_ui.dart';

import 'physics_settlement.dart';

import 'package:shared/widgets/widgets.dart';

import 'concept/concept_player.dart';
import 'learn/learn_sim.dart';
import 'story/story_data.dart';
import 'core/slice_progress.dart';
import 'mastery/mastery_settlement.dart';

import 'core/speed_answer.dart';
import 'p2_speed_questions.dart';

class P2SpeedPage extends StatefulWidget {
  const P2SpeedPage({super.key, required this.questions, required this.texts});

  final List<SpeedQuestion> questions;

  /// 页面文案，来自 ch01-p2-speed.json 的 texts（PH-IN-24）；{name} 占位符按 [_t] 的 args 替换。
  final Map<String, String> texts;

  @override
  State<P2SpeedPage> createState() => _P2SpeedPageState();
}

class _P2SpeedPageState extends State<P2SpeedPage> {
  final TextEditingController _controller = TextEditingController();
  final List<bool> _results = [];
  int _index = 0;
  SpeedJudgement? _last;
  bool _measuredDist = false;
  bool _measuredTime = false;
  bool get _measured => _measuredDist && _measuredTime;

  /// 取文案并代入占位符。
  String _t(String key, [Map<String, Object> args = const {}]) {
    var t = widget.texts[key] ?? '';
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }

  bool get _finished => _index >= widget.questions.length;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final judgement = widget.questions[_index].judge(_controller.text);
    setState(() {
      _last = judgement;
      // 格式问题（无法识别）不计入作答，学生可改后再交。
      if (judgement != SpeedJudgement.unparsable) {
        _results.add(judgement == SpeedJudgement.correct);
      }
    });
  }

  // K2 时间测量概念动画（PH-102-d）：弹层可选观看，跳过或播完都不影响进度。
  Future<void> _openConcept() async {
    final segment = await loadConceptOrNull('K2');
    if (segment == null || !mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConceptPlayer(
          segment: segment,
          animationKey: k2AnimationKey,
          service: k2ServiceFor(),
          onFinished: (_) => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  // K4 速度概念动画（PH-102-g）：弹层可选观看，跳过或播完都不影响作答与进度。
  Future<void> _openSpeedConcept() async {
    final segment = await loadConceptOrNull('K4');
    if (segment == null || !mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConceptPlayer(
          segment: segment,
          animationKey: k4AnimationKey,
          service: k4ServiceFor(),
          onFinished: (_) => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  // K6 斜面测速概念动画（PH-102-j）：弹层可选观看，跳过或播完都不影响进度。
  Future<void> _openInclineConcept() async {
    // PH-IN-81 ⑨：换成真演示——可拖滑杆换档位，看小车沿斜面跑、读路程与时间（只读，不影响进度）。
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LearnSimView(simId: 'ch01_observation_slope'),
                const SizedBox(height: 8),
                LxButton.secondary(
                  key: const Key('concept-skip'),
                  onPressed: () => Navigator.of(ctx).pop(),
                  label: _t('conceptClose'),
                  expand: false,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _next() {
    setState(() {
      _index++;
      _last = null;
      _measuredDist = false;
      _measuredTime = false;
      _controller.clear();
    });
  }

  String feedbackFor(SpeedJudgement j) => _t(switch (j) {
    SpeedJudgement.correct => 'feedbackCorrect',
    SpeedJudgement.wrongValue => 'feedbackWrongValue',
    SpeedJudgement.wrongUnit => 'feedbackWrongUnit',
    SpeedJudgement.missingUnit => 'feedbackMissingUnit',
    SpeedJudgement.unparsable => 'feedbackUnparsable',
  });

  bool get _answered => _last != null && _last != SpeedJudgement.unparsable;

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'physics',
      title: _t('title', {'unit': PhysicsCatalog.current.unit(1).title}),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'p2_speed',
        kind: FeedbackTargetKind.game,
        unit: 'u1',
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                LxButton.secondary(
                  key: const Key('concept-k2-open'),
                  onPressed: _openConcept,
                  label: _t('conceptK2'),
                  expand: false,
                ),
                LxButton.secondary(
                  key: const Key('concept-k4-open'),
                  onPressed: _openSpeedConcept,
                  label: _t('conceptK4'),
                  expand: false,
                ),
                LxButton.secondary(
                  key: const Key('concept-k6-open'),
                  onPressed: _openInclineConcept,
                  label: _t('conceptK6'),
                  expand: false,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _finished ? _buildSummary() : _buildQuestion(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestion(BuildContext context) {
    final q = widget.questions[_index];
    final last = _last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _t('progress', {
                    'n': _index + 1,
                    'total': widget.questions.length,
                  }),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Text(q.prompt, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                Text(
                  _t(_measured ? 'measureDone' : 'measureHint'),
                  key: const Key('p2-measure-hint'),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _measuredDist
                        ? Chip(
                            key: const Key('p2-measure-dist'),
                            label: Text(
                              _t('measureDist', {'v': _fmtNum(q.distanceM)}),
                            ),
                          )
                        : LxButton.secondary(
                            key: const Key('p2-measure-dist'),
                            expand: false,
                            onPressed: () =>
                                setState(() => _measuredDist = true),
                            label: _t('measureDistBtn'),
                          ),
                    _measuredTime
                        ? Chip(
                            key: const Key('p2-measure-time'),
                            label: Text(
                              _t('measureTime', {'v': _fmtNum(q.timeS)}),
                            ),
                          )
                        : LxButton.secondary(
                            key: const Key('p2-measure-time'),
                            expand: false,
                            onPressed: () =>
                                setState(() => _measuredTime = true),
                            label: _t('measureTimeBtn'),
                          ),
                  ],
                ),
                const SizedBox(height: 16),
                LxTextField(
                  key: const Key('p2-answer'),
                  controller: _controller,
                  hint: _t('answerHint'),
                ),
                const SizedBox(height: 12),
                if (last != null)
                  Text(
                    feedbackFor(last),
                    style: TextStyle(
                      color: last == SpeedJudgement.correct
                          ? LxColors.correct
                          : LxColors.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (_answered)
          LxButton.primary(onPressed: _next, label: _t('next'))
        else
          LxButton.primary(
            onPressed: _measured ? _submit : null,
            label: _t('confirm'),
          ),
      ],
    );
  }

  Widget _buildSummary() {
    final correct = _results.where((r) => r).length;
    final passed = passesSliceLevel(correct: correct, total: _results.length);
    return PhysicsSettlement(
      results: _results,
      summaryLine:
          '${_t('summary', {'correct': correct, 'total': _results.length})} '
          '${_t(passed ? 'passed' : 'failed')}',
      learned: [
        SettlementLearnedItem(
          title: '这一局练了什么',
          explanation: settlementText(
            kind: MasteryKind.application,
            results: _results,
          ),
        ),
      ],
      nextLabel: _t('back'),
      onNext: Navigator.canPop(context)
          ? () => Navigator.of(context).pop(passed)
          : null,
    );
  }
}

String _fmtNum(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
