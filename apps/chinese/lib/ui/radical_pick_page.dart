// §6B「字义与词义」第 1 步：偏旁选字界面。
//
// CH-72：外框改共通 v2 LessonScaffold，选项改 ChoiceTile，答对答错改 FeedbackSheet。
// 上方显示偏旁，下方列出候选字，点选带该偏旁的字。
// 选对则进入下一题；选错提示后可立即重选。全部答完后显示完成与重玩。

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart' show GameItem;
import 'package:shared/widgets/widgets.dart'
    show
        ChoiceState,
        ChoiceTile,
        FeedbackSheet,
        LessonScaffold,
        LxCard,
        LxColors,
        SettlementLearnedItem;

import '../domain/streak.dart';
import '../domain/radical_pick_session.dart';
import 'chinese_settlement.dart';
import 'learn_page.dart';
import '../feedback_entry.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

class RadicalPickPage extends StatefulWidget {
  const RadicalPickPage({
    super.key,
    required this.config,
    this.onExit,
    this.onComplete,
  });

  final RadicalPickConfig config;

  /// 由入口注入的返回动作；为空时只显示内容，不显示返回按钮。
  final VoidCallback? onExit;

  /// 本步全部完成（通关）时回调一次，供入口记录单元进度。
  final VoidCallback? onComplete;

  @override
  State<RadicalPickPage> createState() => _RadicalPickPageState();
}

class _RadicalPickPageState extends State<RadicalPickPage> {
  static const _hintIdle = '看上面的提示，点选对的字';

  late RadicalPickSession _session = _newSession();
  final _streak = Streak();
  String _feedback = _hintIdle;
  bool _wrongNow = false;

  /// CH-66-b A2：刚答错的题，翻出讲解卡；点「继续」后本组队尾再出一次。
  RadicalQuestion? _explain;

  /// 刚点错的那个字（讲解卡说明它错在哪）。
  GameItem? _pickedWrong;

  /// 本局出过错的题（共通结算页星级按首次就选对的题数算）。
  final Set<String> _missed = {};

  RadicalPickSession _newSession() =>
      RadicalPickSession(widget.config, requeueOnWrong: true);

  void _pick(int index) {
    final asked = _session.current;
    setState(() {
      switch (_session.pick(index)) {
        case RadicalOutcome.correct:
          _streak.hit(
            retry: asked != null && _missed.contains(asked.answer.id),
          );
          _wrongNow = false;
          _feedback = _session.isComplete ? '全部答完！' : _streak.decorate('对了！');
          if (_session.isComplete) widget.onComplete?.call();
        case RadicalOutcome.wrong:
          _streak.miss();
          _wrongNow = true;
          _explain = asked;
          _pickedWrong = (asked != null && index < asked.options.length)
              ? asked.options[index]
              : null;
          if (asked != null) _missed.add(asked.answer.id);
          _feedback = '再看看，这个字不对';
      }
    });
  }

  void _continue() => setState(() {
    _explain = null;
    _wrongNow = false;
    _feedback = _hintIdle;
  });

  void _restart() {
    setState(() {
      _session = _newSession();
      _missed.clear();
      _streak.reset();
      _feedback = _hintIdle;
      _wrongNow = false;
      _explain = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = _session.current;
    final Widget? sheet;
    if (_explain != null) {
      sheet = FeedbackSheet.explain(
        key: const ValueKey('rp-feedback-sheet'),
        message: _feedback,
        onContinue: _continue,
      );
    } else if (_feedback != _hintIdle) {
      sheet = FeedbackSheet.correct(
        key: const ValueKey('rp-feedback-sheet'),
        message: _feedback,
      );
    } else {
      sheet = null;
    }
    return LessonScaffold(
      subject: 'chinese',
      title: '字音字形辨认',
      report: chineseReportButton(
        targetId: 'radical_pick',
        kind: FeedbackTargetKind.game,
      ),
      phase: 1,
      step: (_session.solvedCount + 1).clamp(1, _session.total),
      total: _session.total,
      onClose: widget.onExit ?? () => Navigator.maybeOf(context)?.maybePop(),
      body: _session.isComplete
          ? _doneBody()
          : ListView(
              children: [
                Text(
                  '已完成 ${_session.solvedCount} / ${_session.total}',
                  key: const ValueKey('progress'),
                  style: const TextStyle(color: LxColors.textSecondary),
                ),
                if (sheet == null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _feedback,
                    key: const ValueKey('feedback'),
                    style: const TextStyle(color: LxColors.text),
                  ),
                ],
                if (_wrongNow) const BackToLearnButton(kind: 'char'),
                const SizedBox(height: 16),
                if (_explain != null)
                  LxCard(
                    key: const ValueKey('explain-card'),
                    child: Text(
                      _explainText(_explain!, _pickedWrong),
                      key: const ValueKey('explain-text'),
                      style: const TextStyle(
                        fontSize: 20,
                        color: LxColors.text,
                      ),
                    ),
                  )
                else if (q != null) ...[
                  LxCard(
                    child: Text(
                      q.radical,
                      key: const ValueKey('radical'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 48,
                        color: LxColors.text,
                      ),
                    ),
                  ),
                  if (q.clue != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      '提示：${q.clue}',
                      key: const ValueKey('rp-clue'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: LxColors.textSecondary),
                    ),
                  ],
                  const SizedBox(height: 16),
                  for (var i = 0; i < q.options.length; i++) ...[
                    ChoiceTile(
                      key: ValueKey('option-${q.options[i].id}'),
                      subject: 'chinese',
                      label: q.options[i].prompt,
                      // 作答前不框出答案、不提示方法。
                      state: ChoiceState.normal,
                      onTap: () => _pick(i),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
                // 讲解框放在题卡下面、与题卡同宽，按钮随内容滚动可见。
                if (!_session.isComplete && sheet != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: sheet,
                  ),
                ],
              ],
            ),
    );
  }

  String get _summary => _streak.summary(
    _session.total,
    firstTry: (_session.total - _missed.length).clamp(0, _session.total),
  );

  Widget _doneBody() => Column(
    children: [
      if (_summary.isNotEmpty)
        Text(
          _summary,
          key: const ValueKey('session-summary'),
          style: const TextStyle(color: LxColors.text),
        ),
      Expanded(
        child: chineseSettlement(
          key: const ValueKey('rp-settlement'),
          firstTryCorrect: (_session.total - _missed.length).clamp(
            0,
            _session.total,
          ),
          total: _session.total,
          // 只列首次答错的题；没答错就不列。
          learned: [
            for (final q in widget.config.questions)
              if (_missed.contains(q.answer.id))
                SettlementLearnedItem(
                  title: q.sound
                      ? '读「${q.radical}」的字是哪个？\n答案：${q.answer.prompt}'
                      : '偏旁「${q.radical}」配哪个字？\n答案：${q.answer.prompt}',
                  explanation: q.answer.hint?.isNotEmpty == true
                      ? q.answer.hint!
                      : (q.sound
                            ? '「${q.answer.prompt}」读作「${q.radical}」。'
                            : '「${q.answer.prompt}」是带「${q.radical}」偏旁的字。'),
                ),
          ],
          onReplay: _restart,
          onForward:
              widget.onExit ?? () => Navigator.maybeOf(context)?.maybePop(),
        ),
      ),
    ],
  );
}

/// 答错讲解：字音题说明点的字读什么，偏旁题说明点的字偏旁是什么，并给出正确字和提示。
String _explainText(RadicalQuestion q, GameItem? picked) {
  final answer = q.answer.prompt;
  final why = picked == null
      ? ''
      : q.sound
      ? '你点的「${picked.prompt}」读${picked.hint?.isNotEmpty == true ? '「${picked.hint}」' : '别的音'}，'
            '不读「${q.radical}」。'
      : '你点的「${picked.prompt}」偏旁是「${picked.hint ?? ''}」，不是「${q.radical}」。';
  final right = q.sound
      ? '读「${q.radical}」的字是「$answer」。'
      : '偏旁「${q.radical}」的字是「$answer」。';
  final clue = q.clue == null ? '' : '${q.clue}。';
  return '$why$right$clue这一题本组末尾再来一次。';
}
