// 数据驱动的选择题关卡页面：题目、文案与反馈都来自关卡数据文件（决定 0024）。
// 玩法与原第二章概念关一致：每题只能作答一次，答错给出追问，最后显示答对数。
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'feedback_entry.dart';
import 'physics_settlement.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/widgets/widgets.dart';

import 'data/choice_level.dart';
import 'lamp/lamp_guide.dart';
import 'lamp/lamp_texts.dart';
import 'story/race_story.dart';
import 'story/rest_reminder_banner.dart';
import 'story/story_chain.dart';

class ChoiceLevelPage extends StatefulWidget {
  const ChoiceLevelPage({
    super.key,
    required this.level,
    required this.lampTexts,
    this.story,
    this.onFinished,
    this.onGoLearn,
    this.initialIndex = 0,
    this.onProgress,
  });

  /// 随时可停不丢进度：从第几题继续（已越界则从头），每答完一题回调已答题数。
  final int initialIndex;
  final void Function(int answered)? onProgress;

  /// 回到本课学习（PH-IN-15）：参数为落点屏号；为空则不显示「先去学」入口。
  final void Function(int screen)? onGoLearn;

  /// 做完全部题目时回调一次（PH-IN-10：按课记录已通过步骤）。
  final VoidCallback? onFinished;

  final ChoiceLevel level;

  /// 灯灯气泡文案（lamp-ui.json）。
  final LampTexts lampTexts;

  /// 可选的前置动画故事段（PH-206）；为空则不显示入口。
  final StorySegment? story;

  @override
  State<ChoiceLevelPage> createState() => _ChoiceLevelPageState();
}

/// 「学到了」只写本关知识点：取反馈里「」中的一句，去掉「回答正确。灯灯：」这类客套话（PH-IN-111）。
String _learnedText(String feedback) {
  final m = RegExp('「(.+)」').firstMatch(feedback);
  return m == null ? feedback : m.group(1)!;
}

class _ChoiceLevelPageState extends State<ChoiceLevelPage> {
  final List<bool> _results = [];
  // 先学后练（PH-IN-15）：有学习入口时，答错的题排到本组末尾再来一次，
  // 答对自动进下一题，小结给连击与「本次学会了」。无学习入口时行为不变。
  late final List<ChoiceQuestion> _queue = List.of(widget.level.questions);
  final Set<ChoiceQuestion> _requeued = {};
  Timer? _autoNext;
  int _streak = 0;
  int _bestStreak = 0;
  late int _index =
      widget.initialIndex > 0 &&
          widget.initialIndex < widget.level.questions.length
      ? widget.initialIndex
      : 0;
  int? _chosen;
  // 灯灯的待机提示和答错追问用本关自己的文案，不套别章（如第一章参照物）的话。
  late final LampController _lamp = LampController(
    texts: widget.lampTexts.withOverrides({
      'idleHint': widget.level.text('hint'),
      if (widget.level.texts['lampAsk'] != null)
        'askWrong': widget.level.texts['lampAsk']!,
    }),
  );

  @override
  void dispose() {
    _autoNext?.cancel();
    _lamp.dispose();
    super.dispose();
  }

  List<ChoiceQuestion> get _questions => _queue;
  bool get _learnFirst => widget.onGoLearn != null;
  bool get _finished => _index >= _questions.length;
  bool get _answered => _chosen != null;

  void _choose(int i) {
    if (_answered) return;
    final q = _questions[_index];
    final ok = q.judge(i);
    setState(() {
      _chosen = i;
      // 重做的题不重复计入首答结果。
      if (!_requeued.contains(q) || !_isRetry) _results.add(ok);
      if (ok) {
        _streak++;
        if (_streak > _bestStreak) _bestStreak = _streak;
      } else {
        _streak = 0;
        if (_learnFirst && _requeued.add(q)) _queue.add(q);
      }
    });
    // 灯灯联动：答对鼓励；答错先问再讲，不显示正确答案。
    if (ok) {
      _lamp.correct();
      // 答对自动进下一题（A3）：留约 1 秒读反馈，不倒计时、不催。
      if (_learnFirst) {
        _autoNext = Timer(const Duration(milliseconds: 1200), () {
          if (mounted && _answered) _next();
        });
      }
    } else {
      _lamp.wrong(null);
    }
  }

  // 当前题是否为末尾重做（排在原题数之后）。
  bool get _isRetry => _index >= widget.level.questions.length;

  void _next() {
    _autoNext?.cancel();
    _lamp.userActed();
    setState(() {
      _index++;
      _chosen = null;
    });
    if (_finished) {
      widget.onFinished?.call();
    } else if (_index < widget.level.questions.length) {
      widget.onProgress?.call(_index);
    }
  }

  // 弹层可选观看，跳过或播完都不影响进度（视觉健康 0043）。
  void _openStory(StorySegment seg) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: SingleChildScrollView(
          child: StoryChain(
            segments: [seg],
            service: echoServiceFor(),
            animationKey: echoAnimationKey,
            onFinished: (_) => Navigator.of(ctx).pop(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final q = _finished ? null : _questions[_index];
    final chosen = _chosen;
    final correct = q != null && chosen != null && q.judge(chosen);
    final total = _questions.length;
    return LessonScaffold(
      subject: 'physics',
      title: widget.level.title,
      phase: 1,
      step: _finished ? total : (_index + 1).clamp(0, total),
      total: total,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: widget.level.id,
        kind: FeedbackTargetKind.game,
        unit: null,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.onGoLearn != null || story != null)
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                if (widget.onGoLearn != null)
                  LxButton.secondary(
                    key: const Key('practice-go-learn'),
                    expand: false,
                    onPressed: () => widget.onGoLearn!(0),
                    label: widget.level.text('goLearn'),
                  ),
                if (story != null)
                  LxButton.secondary(
                    key: const Key('echo-story-open'),
                    expand: false,
                    onPressed: () => _openStory(story),
                    label: widget.level.text('story'),
                  ),
              ],
            ),
          // 休息提示（0043 第 5 条）：随故事挂接的第二章关卡显示，可关闭。
          if (story != null) const RestReminderBanner(),
          Expanded(
            child: _finished ? _buildSummary() : _buildQuestion(context),
          ),
        ],
      ),
      feedback: chosen == null
          ? null
          : correct
          ? FeedbackSheet.correct(message: widget.level.correctFeedback)
          : FeedbackSheet.explain(
              message: _questions[_index].explain == null
                  ? widget.level.wrongFeedback
                  : '这道题的关键：${_questions[_index].explain}',
              onContinue: _next,
            ),
    );
  }

  Widget _buildQuestion(BuildContext context) {
    final q = _questions[_index];
    final chosen = _chosen;
    final correct = chosen != null && q.judge(chosen);
    final scroll = SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LxCard(
            child: Text(
              q.prompt,
              style: const TextStyle(
                fontSize: 20,
                height: 1.5,
                fontWeight: FontWeight.w700,
                color: LxColors.text,
              ),
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, c) {
              // 手机单列，宽屏（≥600）两列。
              final w = c.maxWidth >= 600 ? (c.maxWidth - 12) / 2 : c.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (var i = 0; i < q.options.length; i++)
                    SizedBox(
                      width: w,
                      child: ChoiceTile(
                        key: Key('choice-option-$i'),
                        subject: 'physics',
                        label: q.options[i],
                        state: i == chosen
                            ? (correct
                                  ? ChoiceState.correct
                                  : ChoiceState.selected)
                            : ChoiceState.normal,
                        onTap: _answered ? null : () => _choose(i),
                      ),
                    ),
                ],
              );
            },
          ),
          if (chosen != null && !correct && widget.onGoLearn != null)
            LxButton.secondary(
              key: const Key('practice-back-to-learn'),
              onPressed: () => widget.onGoLearn!(0),
              label: widget.level.text('backToLearn'),
            ),
          const SizedBox(height: 16),
          LampGuide(controller: _lamp, hintText: widget.level.text('hint')),
        ],
      ),
    );
    if (!(_answered && correct)) return scroll;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: scroll),
        const SizedBox(height: 8),
        LxButton.primary(onPressed: _next, label: widget.level.text('next')),
      ],
    );
  }

  Widget _buildSummary() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_learnFirst)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              children: [
                Text(
                  key: const Key('practice-learned'),
                  _requeued.isEmpty
                      ? widget.level.text('learnedAll')
                      : widget.level.text('learnedRequeued', {
                          'n': _requeued.length,
                        }),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, color: LxColors.text),
                ),
                if (_bestStreak >= 3)
                  Text(
                    key: const Key('practice-streak'),
                    widget.level.text('streak', {'n': _bestStreak}),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      color: LxColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        // 结算页接共通统一结算页（PH-IN-83）。
        Expanded(
          child: PhysicsSettlement(
            key: const Key('practice-result'),
            results: _results,
            learned: [
              SettlementLearnedItem(
                title: widget.level.title,
                explanation: _learnedText(widget.level.correctFeedback),
              ),
            ],
            onReplay: widget.onGoLearn == null
                ? null
                : () => widget.onGoLearn!(0),
            onBackToLesson: () => Navigator.of(context).maybePop(),
          ),
        ),
      ],
    );
  }
}
