// §6B「句中运用」第 2 步：句中选词填空界面。
//
// CH-72：外框改共通 v2 LessonScaffold，选项改 ChoiceTile，答对答错改 FeedbackSheet。
// 上方显示带空缺的句子，下方列出候选词，点选能填进空缺的词。
// 选对则进入下一题；选错提示后可立即重选。全部答完后显示完成与重玩。

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart'
    show
        ChoiceState,
        ChoiceTile,
        FeedbackSheet,
        LessonScaffold,
        LxCard,
        LxColors,
        SettlementLearnedItem,
        SettlementPanel;

import '../domain/streak.dart';
import '../domain/sentence_fill_session.dart';
import 'learn_page.dart';
import '../feedback_entry.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

class SentenceFillPage extends StatefulWidget {
  const SentenceFillPage({
    super.key,
    required this.config,
    this.onExit,
    this.title = '句中运用 · 选词填空',
    this.onComplete,
    this.hint = _defaultHint,
  });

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

  /// 答错过的题（按题干），用于结算页的「一次答对」题数。
  final _missed = <String>{};

  SentenceFillSession _newSession() => SentenceFillSession(widget.config);

  void _pick(int index) {
    setState(() {
      switch (_session.pick(index)) {
        case SentenceFillOutcome.correct:
          _streak.hit();
          _wrongNow = false;
          _feedback = _session.isComplete ? '全部答完！' : _streak.decorate('对了！');
          if (_session.isComplete) widget.onComplete?.call();
        case SentenceFillOutcome.wrong:
          _streak.miss();
          final cur = _session.current;
          if (cur != null) _missed.add(cur.sentence);
          _wrongNow = true;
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

  /// 填空题（句中有空位）才给「带框的选项」提示；选择题不框出答案。
  static bool _isBlankQuestion(SentenceFillQuestion q) =>
      !_isQuestionStyle(q) &&
      (q.sentence.contains('（') ||
          q.sentence.contains('___') ||
          q.sentence.contains('＿'));

  @override
  Widget build(BuildContext context) {
    final q = _session.current;
    final Widget? sheet;
    if (_wrongNow) {
      sheet = FeedbackSheet.explain(
        key: const ValueKey('sf-feedback-sheet'),
        message: _feedback,
        onContinue: _continue,
      );
    } else if (_feedback != _hintIdle) {
      sheet = FeedbackSheet.correct(
        key: const ValueKey('sf-feedback-sheet'),
        message: _feedback,
      );
    } else {
      sheet = null;
    }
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
      onClose: widget.onExit ?? () => Navigator.maybeOf(context)?.maybePop(),
      feedback: _session.isComplete ? null : sheet,
      body: ListView(
        children: [
          Text(
            '已完成 ${_session.solvedCount} / ${_session.total}',
            key: const ValueKey('sf-progress'),
            style: const TextStyle(color: LxColors.textSecondary),
          ),
          if (sheet == null) ...[
            const SizedBox(height: 4),
            Text(
              _hintIdle,
              key: const ValueKey('sf-feedback'),
              style: const TextStyle(color: LxColors.text),
            ),
          ],
          if (_wrongNow) const BackToLearnButton(kind: 'skill'),
          const SizedBox(height: 16),
          if (!_wrongNow && q != null && _streak.needsHint)
            Text(
              _isBlankQuestion(q)
                  ? '没关系，这一题给你个提示：看带框的选项。'
                  : '没关系，这一题再把题目读一读，想想本课要点卡里的方法。',
              key: ValueKey('hint-note'),
              style: TextStyle(color: LxColors.text),
            ),
          if (q != null) ...[
            LxCard(
              child: Text(
                q.sentence,
                key: const ValueKey('sf-sentence'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, color: LxColors.text),
              ),
            ),
            const SizedBox(height: 16),
            for (final o in q.options) ...[
              ChoiceTile(
                key: ValueKey('sf-option-${o.id}'),
                subject: 'chinese',
                label: o.prompt,
                state:
                    !_wrongNow &&
                        _streak.needsHint &&
                        _isBlankQuestion(q) &&
                        o.id == q.answer.id
                    ? ChoiceState.selected
                    : ChoiceState.normal,
                onTap: _wrongNow ? null : () => _pick(q.options.indexOf(o)),
              ),
              const SizedBox(height: 8),
            ],
          ],
          if (_session.isComplete) ...[
            Text(
              _streak.summary(_session.total),
              key: const ValueKey('session-summary'),
              style: const TextStyle(color: LxColors.text),
            ),
            SizedBox(
              height: 480,
              child: SettlementPanel(
                key: const ValueKey('sf-settlement'),
                completed: true,
                firstTryCorrect: _session.total - _missed.length,
                total: _session.total,
                learned: [
                  for (final q in widget.config.questions)
                    SettlementLearnedItem(
                      title: q.sentence.replaceFirst('___', q.answer.prompt),
                      explanation: q.answer.hint?.isNotEmpty == true
                          ? q.answer.hint!
                          : '这里要填「${q.answer.prompt}」。',
                    ),
                ],
                onNext:
                    widget.onExit ??
                    () => Navigator.maybeOf(context)?.maybePop(),
                onReplay: _restart,
                onBackToLesson:
                    widget.onExit ??
                    () => Navigator.maybeOf(context)?.maybePop(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
