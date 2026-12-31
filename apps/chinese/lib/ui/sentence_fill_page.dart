// §6B「句中运用」第 2 步：句中选词填空界面。
//
// CH-72：外框改共通 v2 LessonScaffold，选项改 ChoiceTile，答对答错改 FeedbackSheet。
// 上方显示带空缺的句子，下方列出候选词，点选能填进空缺的词。
// 选对则进入下一题；选错提示后可立即重选。全部答完后显示完成与重玩。

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart'
    show
        FeedbackSheet,
        LessonScaffold,
        LxColors,
        PracticeCardLayout,
        PracticeKnowledgeBody,
        PracticeProgressBody,
        PracticeSideCard,
        PracticeOption,
        PracticeOptionGrid,
        PracticeOptionState,
        PracticeQuestionCard,
        SettlementLearnedItem,
        practiceIsWide;

import '../domain/streak.dart';
import '../domain/sentence_fill_session.dart';
import 'chinese_settlement.dart';
import 'learn_page.dart';
import '../feedback_entry.dart';
import 'reveal_on_show.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

class SentenceFillPage extends StatefulWidget {
  const SentenceFillPage({
    super.key,
    required this.config,
    this.onExit,
    this.title = '句中运用 · 选词填空',
    this.onComplete,
    this.hint = _defaultHint,
    this.unitTitle,
    this.lessonName,
    this.lessonGoal,
    this.knowledge,
  });

  /// 本题组考的具体知识点（如「给兴趣小组取名」）；右栏「本题考的知识点」优先写它。
  final String? knowledge;

  /// 宽屏右栏「本题考的知识点」用：单元名、课名、本课一句话目标（没传就用页面标题）。
  final String? unitTitle;
  final String? lessonName;
  final String? lessonGoal;

  static const _defaultHint = '读一读，选出能填进空缺处的词';

  /// 题干提示语；读音题、做法题等非填词题型由入口换成对应说法（CH-136 ③）。
  final String hint;

  final SentenceFillConfig config;

  /// 页面标题，举一反三等复用时可换。
  final String title;

  /// 由入口注入的返回动作；为空时只显示内容，不显示返回按钮。
  final VoidCallback? onExit;

  /// 本步全部完成（通关）时回调一次，供入口记录单元进度。
  final VoidCallback? onComplete;

  @override
  State<SentenceFillPage> createState() => _SentenceFillPageState();
}

class _SentenceFillPageState extends State<SentenceFillPage> {
  String get _hintIdle => widget.hint;

  late SentenceFillSession _session = _newSession();
  final _streak = Streak();
  late String _feedback = widget.hint;
  bool _wrongNow = false;

  /// 刚答错时点的那个选项（标 ✗）；正确答案同时标 ✓，让孩子对照。
  String? _wrongPickId;

  /// 答错过的题（按题干），用于结算页的「一次答对」题数。
  final _missed = <String>{};

  String get _summary => _streak.summary(
    _session.total,
    firstTry: _session.total - _missed.length,
  );

  SentenceFillSession _newSession() => SentenceFillSession(widget.config);

  void _pick(int index) {
    final asked = _session.current;
    setState(() {
      switch (_session.pick(index)) {
        case SentenceFillOutcome.correct:
          _streak.hit(retry: asked != null && _missed.contains(asked.sentence));
          _wrongNow = false;
          _feedback = _session.isComplete ? '全部答完！' : _streak.decorate('对了！');
          if (_session.isComplete) widget.onComplete?.call();
        case SentenceFillOutcome.wrong:
          _streak.miss();
          final cur = _session.current;
          if (cur != null) _missed.add(cur.sentence);
          _wrongNow = true;
          _wrongPickId = (cur != null && index < cur.options.length)
              ? cur.options[index].id
              : null;
          final picked = (cur != null && index < cur.options.length)
              ? cur.options[index].prompt
              : null;
          // 选择题的题干是「问句 ___」，不是句中填空，不能把答案塞进题干读整句（CH-218）。
          final isBlank =
              cur == null ||
              (!_isQuestionStyle(cur) &&
                  (cur.sentence.contains('（') ||
                      cur.sentence.contains('___') ||
                      cur.sentence.contains('＿')));
          final tail = '先看讲解，点「我知道了」稍后再来一次';
          _feedback = picked == null
              ? (isBlank
                    ? '再把整句读一读，看哪个词放进去最合适。$tail'
                    : '再把题目读一读，想想课文里是怎么说的。$tail')
              : (isBlank
                    ? (cur!.explain != null
                          ? '「$picked」放在这里不合适。正确的是「${cur.answer.prompt}」。${cur.explain}$tail'
                          : '「$picked」放在这里不合适。正确的是「${cur.answer.prompt}」，整句读成：${_withStop(_filled(cur))}$tail')
                    : '「$picked」不对。这题的答案是「${cur.answer.prompt}」。${cur.explain ?? '再读一遍题目，想想为什么选它。'}$tail');
      }
    });
  }

  /// 答错讲解点「我知道了」：该题放到本组队尾再出一次（CH-RV-92 A2）。
  void _continue() {
    setState(() {
      _session.continueAfterWrong();
      _wrongNow = false;
      _wrongPickId = null;
      _feedback = _hintIdle;
    });
  }

  void _restart() {
    setState(() {
      _session = _newSession();
      _streak.reset();
      _missed.clear();
      _feedback = _hintIdle;
      _wrongNow = false;
      _wrongPickId = null;
    });
  }

  /// 句末已有标点就不再补句号，避免出现「。。」。
  static String _withStop(String s) =>
      RegExp(r'[。！？!?.]$').hasMatch(s) ? s : '$s。';

  /// 把正确答案放进空位后的整句（讲解用）。没有空位标记时原样返回。
  static String _filled(SentenceFillQuestion q) {
    final a = q.answer.prompt;
    final blank = RegExp(r'（\s*）|\(\s*\)|_{3}|＿+');
    return blank.hasMatch(q.sentence)
        ? q.sentence.replaceFirst(blank, '「$a」')
        : q.sentence;
  }

  /// 选择题：题干以问句或冒号结尾，后面只跟一个收尾的空位（课后题、园地题等）。
  static bool _isQuestionStyle(SentenceFillQuestion q) =>
      RegExp(r'[？?：:]\s*_{3}$').hasMatch(q.sentence.trimRight());

  @override
  Widget build(BuildContext context) {
    final q = _session.current;
    final Widget? sheet;
    if (_wrongNow) {
      sheet = RevealOnShow(
        child: FeedbackSheet.explain(
          key: const ValueKey('sf-feedback-sheet'),
          message: _feedback,
          onContinue: _continue,
        ),
      );
    } else if (_feedback != _hintIdle) {
      sheet = FeedbackSheet.correct(
        key: const ValueKey('sf-feedback-sheet'),
        message: _feedback,
      );
    } else {
      sheet = null;
    }
    final onExit =
        widget.onExit ?? () => Navigator.maybeOf(context)?.maybePop();
    if (_session.isComplete) {
      return LessonScaffold(
        subject: 'chinese',
        title: widget.title,
        report: chineseReportButton(
          targetId: 'sentence_fill',
          kind: FeedbackTargetKind.game,
        ),
        phase: 1,
        step: _session.solvedCount,
        total: _session.total,
        onClose: onExit,
        body: Column(
          children: [
            if (_summary.isNotEmpty)
              Text(
                _summary,
                key: const ValueKey('session-summary'),
                style: const TextStyle(color: LxColors.text),
              ),
            Expanded(
              child: chineseSettlement(
                key: const ValueKey('sf-settlement'),
                firstTryCorrect: _session.total - _missed.length,
                total: _session.total,
                // 只列首次答错的题和讲解；做对的不列。
                learned: [
                  for (final q in widget.config.questions)
                    if (_missed.contains(q.sentence))
                      SettlementLearnedItem(
                        title: '${q.sentence}\n答案：${q.answer.prompt}',
                        explanation: q.explain?.isNotEmpty == true
                            ? q.explain!
                            : (q.answer.hint?.isNotEmpty == true
                                  ? q.answer.hint!
                                  : '这里要填「${q.answer.prompt}」。'),
                      ),
                ],
                onReplay: _restart,
                onForward: onExit,
                forwardLabel: '下一步',
              ),
            ),
          ],
        ),
      );
    }
    final wide = practiceIsWide(context);
    return LessonScaffold(
      subject: 'chinese',
      title: widget.title,
      report: chineseReportButton(
        targetId: 'sentence_fill',
        kind: FeedbackTargetKind.game,
      ),
      phase: 1,
      step: (_session.solvedCount + 1).clamp(1, _session.total),
      total: _session.total,
      onClose: onExit,
      body: PracticeCardLayout(
        feedback: sheet,
        tight: !wide && _wrongNow,
        sideCards: [
          PracticeSideCard(
            title: '本课进度',
            child: PracticeProgressBody(
              subject: 'chinese',
              done: _session.solvedCount,
              total: _session.total,
            ),
          ),
          // 没有具体的知识点名就整块不显示，不留空标签。
          if (widget.knowledge != null && widget.knowledge!.isNotEmpty)
            PracticeSideCard(
              title: '本题考的知识点',
              child: PracticeKnowledgeBody(
                unitTitle: widget.unitTitle ?? widget.title,
                lessonName: widget.lessonName,
                goal: widget.knowledge,
              ),
            ),
        ],
        narrowInfo: Text(
          '已完成 ${_session.solvedCount} / ${_session.total}',
          key: const ValueKey('sf-progress'),
          style: const TextStyle(color: LxColors.textSecondary),
        ),
        card: (minHeight) => PracticeQuestionCard(
          wide: wide,
          tight: !wide && _wrongNow,
          minHeight: minHeight,
          stem: q == null
              ? const SizedBox.shrink()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 作答前只写题目要求，不提示方法、不框出答案。
                    Text(
                      _hintIdle,
                      key: const ValueKey('sf-feedback'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: LxColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      q.sentence,
                      key: const ValueKey('sf-sentence'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        color: LxColors.text,
                      ),
                    ),
                    if (_wrongNow) const BackToLearnButton(kind: 'skill'),
                  ],
                ),
          options: PracticeOptionGrid(
            children: [
              if (q != null)
                for (final o in q.options)
                  PracticeOption(
                    key: ValueKey('sf-option-${o.id}'),
                    subject: 'chinese',
                    label: o.prompt,
                    compact: !wide && _wrongNow,
                    // 答错后：选错的标 ✗，正确答案标 ✓，其余照常。
                    state: !_wrongNow
                        ? PracticeOptionState.normal
                        : o.id == _wrongPickId
                        ? PracticeOptionState.wrong
                        : o.id == q.answer.id
                        ? PracticeOptionState.correct
                        : PracticeOptionState.normal,
                    onTap: _wrongNow ? null : () => _pick(q.options.indexOf(o)),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
