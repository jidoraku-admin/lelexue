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
import 'lamp/lamp_mascot.dart';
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
    this.onReached,
    this.unitTitle,
    this.lessonName,
    this.lessonGoal,
    this.sceneImage,
  });

  /// 做完一组且首次作答达到 1★ 时回调（课的「练」按这个记，口径：练到 1 星）。
  final VoidCallback? onReached;

  /// 右栏「本题考的知识点」和手机上的考点小字；没传就用关卡名。
  final String? unitTitle;
  final String? lessonName;
  final String? lessonGoal;

  /// 题卡顶部淡色横幅的本章场景图；没有传 null。
  final Widget? sceneImage;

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
  // 本组首次作答就答错的题（结算页「这一局的错题」用）。
  final List<ChoiceQuestion> _missed = [];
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
        if (!_isRetry && !_missed.contains(q)) _missed.add(q);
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
      final c = _results.where((r) => r).length;
      if (settlementStars(c, _results.length) >= 1) widget.onReached?.call();
    } else if (_index < widget.level.questions.length) {
      widget.onProgress?.call(_index);
    }
  }

  // 结算页的「再练一组 / 再玩一组」：本组从头再来，成绩重新计。
  void _restart() {
    _autoNext?.cancel();
    setState(() {
      _results.clear();
      _queue
        ..clear()
        ..addAll(widget.level.questions);
      _requeued.clear();
      _missed.clear();
      _streak = 0;
      _bestStreak = 0;
      _index = 0;
      _chosen = null;
    });
    widget.onProgress?.call(0);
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
    final wideTop = practiceIsWide(context);
    return LessonScaffold(
      subject: 'physics',
      // 页头只写本课名（关卡名很长，手机上会折行）；题号只在页内出现一处。
      title: widget.lessonName == null ? widget.level.title : '练习',
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: widget.level.id,
        kind: FeedbackTargetKind.game,
        unit: null,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 答完后（反馈要同屏可见）收起这一行，「回到学习」已在反馈区。
          if (!_finished &&
              !_answered &&
              ((wideTop && widget.onGoLearn != null) || story != null))
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                // 手机上「先去学」放进题卡上方的小字行，宽屏放在这里。
                if (wideTop && widget.onGoLearn != null)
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
    );
  }

  /// 答题页（共用 practice_templates）：题干与选项在一张卡里；答错标 ✗、同时标出正确答案 ✓，
  /// 讲解（含做法）和「回到学习」固定在题卡下方同屏可见；宽屏右栏放「本课进度」「本题考的知识点」。
  Widget _buildQuestion(BuildContext context) {
    final q = _questions[_index];
    final chosen = _chosen;
    final answered = chosen != null;
    final correct = answered && q.judge(chosen);
    final wrongNow = answered && !correct;
    final wide = practiceIsWide(context);
    final tight = !wide && answered;
    final base = widget.level.questions.length;
    final inRetry = _index >= base;
    final retryNo = inRetry ? _index - base + 1 : 0;
    final done = _index.clamp(0, base);
    final unitTitle = widget.unitTitle ?? widget.level.title;

    PracticeOptionState optState(int i) {
      if (!answered) return PracticeOptionState.normal;
      if (i == chosen) {
        return correct
            ? PracticeOptionState.correct
            : PracticeOptionState.wrong;
      }
      if (wrongNow && i == q.correctIndex) return PracticeOptionState.correct;
      return PracticeOptionState.normal;
    }

    // 作答前只放鼓励，不说方法（方法一说等于先把答案说了）；答完才出现针对这题的话。
    final opening = !answered
        ? '灯灯：慢慢看题，选一个你觉得对的答案。'
        : (correct ? '灯灯：答对啦！' : '灯灯：别急，看看下面的讲解。');

    Widget cardOf(double minHeight) => PracticeQuestionCard(
      wide: wide,
      tight: tight,
      minHeight: minHeight,
      onPause: () => Navigator.of(context).maybePop(),
      // 答完后（宽屏，或手机答错）收起横幅，讲解和两个按钮同屏可见。
      strip: (answered && (wide || wrongNow))
          ? null
          : PracticeSceneStrip(
              subject: 'physics',
              image: widget.sceneImage,
              height: wide ? (answered ? 48 : 96) : (tight ? 36 : 56),
              guide: ListenableBuilder(
                listenable: _lamp,
                builder: (_, _) => LampMascot(state: _lamp.state),
              ),
              opening: Text(
                opening,
                key: const Key('guide-opening'),
                maxLines: tight ? 1 : 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: tight ? 13 : 15,
                  fontWeight: FontWeight.w600,
                  color: LxColors.text,
                ),
              ),
            ),
      stem: Text(
        q.prompt,
        key: const Key('prompt'),
        textAlign: wide ? TextAlign.center : TextAlign.start,
        style: TextStyle(
          fontSize: wide ? (answered ? 24 : 30) : (tight ? 19 : 21),
          height: 1.4,
          fontWeight: FontWeight.w800,
          color: LxColors.text,
        ),
      ),
      options: PracticeOptionGrid(
        children: [
          for (var i = 0; i < q.options.length; i++)
            // 手机答错后反馈占大半屏：题卡区可上下滑，四个选项都能滑到。
            PracticeOption(
                key: Key('choice-option-$i'),
                subject: 'physics',
                label: q.options[i],
                big: wide && !answered,
                compact: answered,
                state: optState(i),
                onTap: answered ? null : () => _choose(i),
              ),
        ],
      ),
    );

    // 答完后固定在题卡下方的反馈区：讲解 / 下一题、回到学习，同屏可见。
    final Widget? feedback = !answered
        ? null
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (correct)
                FeedbackSheet.correct(
                  key: const Key('feedback'),
                  message: widget.level.correctFeedback,
                )
              else
                FeedbackSheet.explain(
                  key: const Key('feedback'),
                  // 答错写出正确答案和做法（过程），不只一句「再想想」。
                  message:
                      '正确答案：${q.options[q.correctIndex]}\n'
                      '${q.explain == null ? widget.level.wrongFeedback : '这道题的关键：${q.explain}'}',
                  onContinue: _next,
                ),
              if (wrongNow && widget.onGoLearn != null)
                // 「回到学习」放进同一块讲解底色里，和讲解框同宽，一眼是一个整体。
                ColoredBox(
                  color: LxColors.explainBg,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 360),
                        child: LxButton.secondary(
                          key: const Key('practice-back-to-learn'),
                          onPressed: () => widget.onGoLearn!(0),
                          label: widget.level.text('backToLearn'),
                        ),
                      ),
                    ),
                  ),
                ),
              if (correct) ...[
                const SizedBox(height: 8),
                LxButton.primary(
                  key: const Key('practice-next'),
                  onPressed: _next,
                  label: widget.level.text('next'),
                ),
              ],
            ],
          );

    return PracticeCardLayout(
      card: cardOf,
      feedback: feedback,
      tight: tight,
      narrowInfo: _NarrowInfo(
        done: done,
        total: base,
        retryNo: retryNo,
        topic: widget.lessonName ?? unitTitle,
        onGoLearn: widget.onGoLearn == null ? null : () => widget.onGoLearn!(0),
        goLearnLabel: widget.level.text('goLearn'),
      ),
      sideCards: [
        PracticeSideCard(
          title: '本课进度',
          child: PracticeProgressBody(
            subject: 'physics',
            done: done,
            total: base,
            retryNo: retryNo,
          ),
        ),
        PracticeSideCard(
          title: '本题考的知识点',
          child: PracticeKnowledgeBody(
            unitTitle: unitTitle,
            lessonName: widget.lessonName,
            goal: widget.lessonGoal,
          ),
        ),
      ],
    );
  }

  Widget _buildSummary() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_learnFirst &&
            settlementStars(_results.where((r) => r).length, _results.length) >=
                1)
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
        // 结算页接共通统一结算页（PH-IN-83）：答错的题列「这一局的错题」并写出做法；
        // 全对时列本关学到的知识点。没到 1★ 主按钮是「再练一组」。
        Expanded(
          child: PhysicsSettlement(
            key: const Key('practice-result'),
            results: _results,
            summaryLine:
                settlementStars(
                      _results.where((r) => r).length,
                      _results.length,
                    ) >=
                    1
                ? null
                : '还要再练：${widget.lessonName ?? widget.level.title}',
            learnedTitle: _missed.isEmpty ? '这一局学到了什么' : '这一局的错题',
            learned: _missed.isEmpty
                ? [
                    SettlementLearnedItem(
                      title: widget.level.title,
                      explanation: _learnedText(widget.level.correctFeedback),
                    ),
                  ]
                : [
                    for (final q in _missed)
                      SettlementLearnedItem(
                        title: _stripGuide(q.prompt),
                        explanation:
                            '正确答案：${q.options[q.correctIndex]}。'
                            '${q.explain ?? ''}',
                      ),
                  ],
            onReplay: _restart,
            onBackToLesson: () => Navigator.of(context).maybePop(),
          ),
        ),
      ],
    );
  }
}

/// 手机上题卡上方的一行进度小字：进度条 + 第 i / n 题 + 考点。
class _NarrowInfo extends StatelessWidget {
  const _NarrowInfo({
    required this.done,
    required this.total,
    required this.retryNo,
    required this.topic,
    this.onGoLearn,
    this.goLearnLabel = '先去学',
  });
  final VoidCallback? onGoLearn;
  final String goLearnLabel;
  final int done;
  final int total;
  final int retryNo;
  final String topic;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: total <= 0 ? 0 : done / total,
                minHeight: 8,
                backgroundColor: LxColors.tileEdge,
                color: LxColors.subjectColor('physics'),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            retryNo > 0
                ? '再练 $retryNo 题'
                : '第 ${(done + 1).clamp(1, total)} / $total 题',
            style: const TextStyle(fontSize: 13, color: LxColors.textSecondary),
          ),
        ],
      ),
      const SizedBox(height: 2),
      Row(
        children: [
          Expanded(
            child: Text(
              '考点：$topic',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: LxColors.textSecondary,
              ),
            ),
          ),
          if (onGoLearn != null)
            TextButton(
              key: const Key('practice-go-learn'),
              onPressed: onGoLearn,
              style: TextButton.styleFrom(
                minimumSize: const Size(64, 44),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(goLearnLabel),
            ),
        ],
      ),
    ],
  );
}

/// 错题列表里只写题干本身：去掉「灯灯：」这类说话人前缀。
String _stripGuide(String prompt) =>
    prompt.replaceFirst(RegExp(r'^\s*灯灯[:：]\s*'), '');
