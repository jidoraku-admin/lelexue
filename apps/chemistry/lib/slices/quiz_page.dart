import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../content/chemistry_guide.dart';
import 'chemistry_result.dart';
import '../content/question.dart';
import '../scoring/chemistry_scoring.dart';
import 'report_entry.dart';

/// 学科内选择题页面（E1、E3 共用）。答对与答错都给出原理解释，不扣分。
class QuizPage extends StatefulWidget {
  const QuizPage({
    super.key,
    required this.title,
    required this.questions,
    required this.scoring,
    this.safetyNotice,
    this.experiment = false,
    this.guideOpening,
    this.guideCleared,
    this.onBackToLearn,
  });

  /// 先学后练（C-IN-12）：不为空时进入学习联动模式——答对自动进下一题并计连击；
  /// 答错直接给讲解与「回到学习」按钮，本组末尾再来一次。为空时保持原行为。
  final Future<void> Function(Question q)? onBackToLearn;

  final String title;
  final List<Question> questions;
  final ChemistryScoring scoring;

  /// 安全提示：不为空时在每一题（每一步）顶部常驻显示。
  final String? safetyNotice;

  /// 实验类题页才显示「向导提醒」与装置类答错鼓励；普通题页只给题目相关反馈。
  final bool experiment;

  /// 向导（烧杯或氧博士）的开场台词，显示在第一题之前。
  final String? guideOpening;

  /// 向导的通关台词，全部答完后在结果页显示。
  final String? guideCleared;

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  int _index = 0;
  int? _selected;
  int _newMasteryCount = 0;
  bool _finished = false;
  int _streak = 0;
  int _wrongRun = 0;
  int _bestStreak = 0;
  late final List<Question> _queue = [...widget.questions];
  final Set<String> _retried = {};
  final Set<String> _missedFirst = {};
  final Set<String> _learnedPoints = {};

  bool get _linked => widget.onBackToLearn != null;
  Question get _current => _queue[_index];

  void _choose(int option) {
    if (_selected != null) return;
    final q = _current;
    final correct = q.isCorrect(option);
    final reached = widget.scoring.recordAnswer(
      knowledgePointId: q.knowledgePointId,
      level: q.level,
      correct: correct,
      answeredAt: DateTime.now().toUtc(),
      newContext: q.level == 3,
      questionId: q.id,
    );
    setState(() {
      _selected = option;
      if (correct) {
        _streak++;
        if (_streak > _bestStreak) _bestStreak = _streak;
        _learnedPoints.add(q.knowledgePointId);
        _wrongRun = 0;
      } else {
        _streak = 0;
        _wrongRun++;
        _missedFirst.add(q.id);
      }
      if (reached) _newMasteryCount++;
    });
    if (_linked && correct) _next();
  }

  /// 分类作答：[placed] 为每个说法是否被放进「对的」。全部放对才算答对，
  /// 答错时记为选了第一个放错的说法，沿用原有反馈与计分。
  void _submitClassify(List<bool> placed) {
    final q = _current;
    var pick = q.answerIndex;
    for (var i = 0; i < placed.length; i++) {
      if (placed[i] != (i == q.answerIndex)) {
        pick = i == q.answerIndex ? (i + 1) % placed.length : i;
        break;
      }
    }
    _choose(pick);
  }

  void _next() {
    // 答错的题在离开该题时才排到队尾：当前题的「第 N / M 题」不在讲解页里跳变，
    // 之后总题数按真实题数（原题数 + 重做题数）显示（C-IN-86）。
    final cur = _current;
    if (_linked && _selected != null && !cur.isCorrect(_selected!)) {
      if (_retried.add(cur.id)) _queue.add(cur);
    }
    if (_index + 1 >= _queue.length) {
      setState(() => _finished = true);
    } else {
      setState(() {
        _index++;
        _selected = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      return LessonScaffold(
        subject: 'chemistry',
        title: widget.title,
        report: ChemReportButton(targetId: widget.title),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: _buildSummary(),
          ),
        ),
      );
    }
    final q = _current;
    final answered = _selected != null;
    return LessonScaffold(
      subject: 'chemistry',
      title: widget.title,
      report: ChemReportButton(targetId: widget.title),
      phase: 1,
      step: _index + 1,
      total: _queue.length,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(child: _buildQuestion()),
      feedback: answered && !(_linked && _selected == q.answerIndex)
          ? _buildFeedback(q)
          : null,
    );
  }

  Widget _buildFeedback(Question q) {
    final right = _selected == q.answerIndex;
    final last = _index + 1 >= _queue.length;
    final extra = Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!right)
            Text(
              '向导：${widget.experiment ? guideWrongLine : '看看上面的解释，找到这道题的关键，下次就能答对。'}',
              key: const Key('guide-wrong'),
              style: const TextStyle(color: LxColors.text),
            ),
          if (_linked && !right && _wrongRun >= 2)
            const Text(
              '连续两题没答对，先回到学习看一遍再练，不扣分。',
              key: Key('quiz-step-down-hint'),
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          if (_linked && !right)
            LxButton.secondary(
              key: const Key('quiz-back-to-learn'),
              expand: false,
              onPressed: () => widget.onBackToLearn!(q),
              label: '回到学习',
            ),
          LxButton.primary(
            key: const Key('quiz-next'),
            label: last ? '查看结果' : '下一题',
            onPressed: _next,
          ),
        ],
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (right)
          FeedbackSheet.correct(
            message: q.explanation,
            mascot: const Mascot(MascotPose.happy),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            decoration: const BoxDecoration(
              color: LxColors.explainBg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Row(
              children: [
                const Mascot(MascotPose.think, size: 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '再想想。正确答案是：${q.options[q.answerIndex]}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: LxColors.text,
                        ),
                      ),
                      Text(
                        q.explanation,
                        style: const TextStyle(
                          fontSize: 16,
                          color: LxColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ColoredBox(
          color: right ? LxColors.correctBg : LxColors.explainBg,
          child: extra,
        ),
      ],
    );
  }

  Widget _buildQuestion() {
    final q = _current;
    final answered = _selected != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.experiment) ...[
          Text(
            '向导提醒：$guideSafetyLine',
            key: const Key('guide-safety'),
            style: const TextStyle(color: LxColors.text),
          ),
          const SizedBox(height: 12),
        ],
        if (widget.safetyNotice != null) ...[
          _SafetyBanner(text: widget.safetyNotice!),
          const SizedBox(height: 12),
        ],
        if (_index == 0) ...[
          Text(
            '向导：${widget.guideOpening ?? guideOpeningLine}',
            key: const Key('guide-opening'),
          ),
          const SizedBox(height: 12),
        ],
        if (_linked && _streak >= 2)
          Text(
            '连击 $_streak',
            key: const Key('quiz-streak'),
            style: const TextStyle(color: LxColors.text),
          ),
        LxCard(
          large: true,
          child: Text(
            q.prompt,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: LxColors.text,
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (q.level == 2 && q.options.length >= 2)
          // C-IN-81 ⑦：应用档改成分类——把每个说法放进「对的」或「不对」。
          _ClassifyOptions(
            key: ValueKey('classify-${q.id}-$_index'),
            options: q.options,
            answerIndex: q.answerIndex,
            answered: answered,
            onSubmit: _submitClassify,
          )
        else if (q.level == 3 && q.options.length >= 3)
          // C-IN-81 ⑦：迁移档改成排除法——逐个划掉不对的，剩下的就是答案。
          _EliminateOptions(
            key: ValueKey('eliminate-${q.id}-$_index'),
            options: q.options,
            answerIndex: q.answerIndex,
            answered: answered,
            onSubmit: _choose,
          )
        else
          // 手机单列、宽屏（内容区≥600）两列；选项大卡高≥64、字号≥18。
          LayoutBuilder(
            builder: (context, c) {
              final twoCols = c.maxWidth >= 600;
              final w = twoCols ? (c.maxWidth - 12) / 2 : c.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (var i = 0; i < q.options.length; i++)
                    SizedBox(
                      width: w,
                      child: ChoiceTile(
                        subject: 'chemistry',
                        label: q.options[i],
                        state: !answered
                            ? ChoiceState.normal
                            : i == q.answerIndex
                            ? ChoiceState.correct
                            : i == _selected
                            ? ChoiceState.selected
                            : ChoiceState.normal,
                        onTap: answered ? null : () => _choose(i),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }

  Widget _buildSummary() {
    // 星级随首次正确率：错题回收再答对不算首次答对，总数按原题数。
    final total = widget.questions.length;
    return ChemistryResult(
      correct: total - _missedFirst.length,
      total: total,
      learnedCount: _linked ? _learnedPoints.length : _newMasteryCount,
      extraLine: _linked
          ? '本次学会了：${_learnedPoints.length} 个知识点，最高连击 $_bestStreak'
          : null,
      guideLine: widget.guideCleared ?? guideClearedLine,
      learned: learnedFromQuestions(_queue),
    );
  }
}

/// 应用档的分类玩法：每个说法点「对的」或「不对」放进篮子，放完点「确认」。
class _ClassifyOptions extends StatefulWidget {
  const _ClassifyOptions({
    super.key,
    required this.options,
    required this.answerIndex,
    required this.answered,
    required this.onSubmit,
  });

  final List<String> options;
  final int answerIndex;
  final bool answered;
  final void Function(List<bool> placed) onSubmit;

  @override
  State<_ClassifyOptions> createState() => _ClassifyOptionsState();
}

class _ClassifyOptionsState extends State<_ClassifyOptions> {
  late final List<bool?> _placed = List.filled(widget.options.length, null);

  @override
  Widget build(BuildContext context) {
    final ready = _placed.every((e) => e != null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '把每个说法放进篮子：对的放「对的」，不对的放「不对」。',
          key: Key('classify-hint'),
          style: TextStyle(color: LxColors.text),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < widget.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: LxCard(
              key: Key('classify-card-$i'),
              color: !widget.answered
                  ? Colors.white
                  : (_placed[i] == (i == widget.answerIndex)
                        ? LxColors.correctBg
                        : LxColors.explainBg),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.options[i],
                    style: const TextStyle(fontSize: 18, color: LxColors.text),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final v in [true, false])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _placed[i] == v
                              ? LxButton.primary(
                                  key: Key('classify-${v ? 'yes' : 'no'}-$i'),
                                  label: v ? '对的' : '不对',
                                  expand: false,
                                  onPressed: widget.answered
                                      ? null
                                      : () => setState(() => _placed[i] = v),
                                )
                              : LxButton.secondary(
                                  key: Key('classify-${v ? 'yes' : 'no'}-$i'),
                                  label: v ? '对的' : '不对',
                                  expand: false,
                                  onPressed: widget.answered
                                      ? null
                                      : () => setState(() => _placed[i] = v),
                                ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        if (!widget.answered)
          LxButton.primary(
            key: const Key('classify-submit'),
            label: '确认',
            onPressed: ready
                ? () => widget.onSubmit([for (final e in _placed) e == true])
                : null,
          ),
      ],
    );
  }
}

/// 迁移档的排除法玩法：点说法把它划掉，只剩一个时点「确认」，剩下的就是你的答案。
class _EliminateOptions extends StatefulWidget {
  const _EliminateOptions({
    super.key,
    required this.options,
    required this.answerIndex,
    required this.answered,
    required this.onSubmit,
  });

  final List<String> options;
  final int answerIndex;
  final bool answered;
  final void Function(int option) onSubmit;

  @override
  State<_EliminateOptions> createState() => _EliminateOptionsState();
}

class _EliminateOptionsState extends State<_EliminateOptions> {
  late final List<bool> _out = List.filled(widget.options.length, false);

  int get _left => _out.where((e) => !e).length;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '排除法：点一下划掉你认为不对的说法，只剩一个时点「确认」。再点一次可以恢复。',
          key: Key('eliminate-hint'),
          style: TextStyle(color: LxColors.text),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < widget.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              key: Key('eliminate-card-$i'),
              onTap: widget.answered
                  ? null
                  : () => setState(() => _out[i] = !_out[i]),
              child: LxCard(
                color: widget.answered && i == widget.answerIndex
                    ? LxColors.correctBg
                    : (_out[i] ? LxColors.explainBg : Colors.white),
                padding: const EdgeInsets.all(12),
                child: Text(
                  widget.options[i],
                  style: TextStyle(
                    fontSize: 18,
                    color: LxColors.text,
                    decoration: _out[i] ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
            ),
          ),
        if (!widget.answered)
          LxButton.primary(
            key: const Key('eliminate-submit'),
            label: '确认',
            onPressed: _left == 1
                ? () => widget.onSubmit(_out.indexOf(false))
                : null,
          ),
      ],
    );
  }
}

class _SafetyBanner extends StatelessWidget {
  const _SafetyBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return LxCard(
      key: const Key('safety-notice'),
      color: LxColors.explainBg,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: LxColors.brandEdge),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '安全提示：$text',
              style: const TextStyle(color: LxColors.text),
            ),
          ),
        ],
      ),
    );
  }
}
