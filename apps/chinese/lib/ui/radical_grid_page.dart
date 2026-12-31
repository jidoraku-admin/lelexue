// CH-72：外框改共通 v2 LessonScaffold，重来按钮改 LxButton，字格改共通 ChoiceTile。
// CH-61-a：找字（选出偏旁一致的字），替代原「限时选择（下落）」。
//
// S-45-z 真人测试反馈：字从上往下移动，眼睛要一直追着看，很累。
// 改为全部字静止排成格子，学生按题干逐个点出偏旁一致的字，不限时、不移动。
// 练的知识点与题量不变：仍用 stepC_falling 的目标字与干扰字，仍由共通 FallingChoiceEngine
// 判定命中与误选（catchItem），生命数沿用配置，
// 界面改为提示性的「还可以试 N 次」，用完不出失败画面，改为讲解加「继续，再来一次」（CH-66-b，A2）；全部目标字选出即通关。

import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart'
    show
        ChoiceState,
        ChoiceTile,
        FeedbackSheet,
        LessonScaffold,
        LxColors,
        SettlementLearnedItem;

import '../domain/streak.dart';
import 'learn_page.dart';
import '../feedback_entry.dart';
import 'reveal_on_show.dart';
import 'chinese_settlement.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

class RadicalGridPage extends StatefulWidget {
  const RadicalGridPage({
    super.key,
    required this.config,
    required this.question,
    this.random,
    this.onExit,
    this.onComplete,
  });

  final FallingChoiceConfig config;

  /// 题干，例如「选出偏旁为扌的字」。
  final String question;

  /// 测试时注入以固定排列顺序。
  final Random? random;

  final VoidCallback? onExit;

  /// 本步全部完成（通关）时回调一次，供入口记录单元进度。
  final VoidCallback? onComplete;

  @override
  State<RadicalGridPage> createState() => _RadicalGridPageState();
}

class _RadicalGridPageState extends State<RadicalGridPage> {
  late FallingChoiceEngine _engine;
  late List<GameItem> _cards;
  final Set<String> _picked = {};
  final Set<String> _wrong = {};
  final _streak = Streak();
  String _feedback = '';
  bool _wrongNow = false;

  static const _hint = '看清题目，把符合题目的字都点出来';

  @override
  void initState() {
    super.initState();
    _begin();
  }

  void _begin() {
    _engine = FallingChoiceEngine()..start(widget.config);
    _cards = [...widget.config.targets, ...widget.config.distractors]
      ..shuffle(widget.random);
    _picked.clear();
    _wrong.clear();
    _wrongNow = false;
    _streak.reset();
    _feedback = _hint;
  }

  void _pick(GameItem item) {
    if (_engine.finished) return;
    if (_picked.contains(item.id) || _wrong.contains(item.id)) return;
    final ok = _engine.catchItem(item);
    setState(() {
      if (ok) {
        _picked.add(item.id);
        _wrongNow = false;
        _streak.hit();
        _feedback = _streak.decorate('找对了：${item.prompt}');
      } else {
        _wrong.add(item.id);
        _streak.miss();
        _wrongNow = true;
        final left = widget.config.targets
            .where((t) => !_picked.contains(t.id))
            .toList();
        _feedback = left.isEmpty
            ? '「${item.prompt}」不是，再看看题目'
            : '「${item.prompt}」不是。要找的字里有「${left.first.prompt}」，再看看题目';
      }
    });
    if (_engine.won) widget.onComplete?.call();
  }

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'chinese',
      title: '找字',
      report: chineseReportButton(
        targetId: 'radical_grid',
        kind: FeedbackTargetKind.game,
      ),
      phase: 1,
      step: _engine.caughtCount,
      total: widget.config.targets.length,
      onClose: widget.onExit ?? () => Navigator.of(context).maybePop(),
      // 结算页占满本页、按钮固定在底栏；没做完是题目和格子。
      body: _engine.finished
          ? _result()
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    widget.question,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: LxColors.text,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '还可以试 ${_engine.lives} 次，已找到 ${_engine.caughtCount}/${widget.config.targets.length}',
                    key: const ValueKey('pick-status'),
                    style: const TextStyle(color: LxColors.textSecondary),
                  ),
                  if (!_wrongNow)
                    Text(
                      _feedback,
                      key: const ValueKey('pick-feedback'),
                      style: const TextStyle(color: LxColors.text),
                    ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _grid(context),
                          // 讲解框在格子（题卡）下面、同宽，随内容滚动，按钮完整可见。
                          if (_wrongNow && !_engine.finished) ...[
                            const SizedBox(height: 16),
                            RevealOnShow(
                              child: FeedbackSheet.explain(
                                key: const ValueKey('pick-feedback'),
                                message: _feedback,
                                onContinue: () =>
                                    setState(() => _wrongNow = false),
                              ),
                            ),
                            const BackToLearnButton(kind: 'char'),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _grid(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: [for (final item in _cards) _card(item)],
    );
  }

  Widget _card(GameItem item) {
    final done = _picked.contains(item.id);
    final wrong = _wrong.contains(item.id);
    return SizedBox(
      width: 84,
      child: ChoiceTile(
        key: ValueKey('pick-${item.id}'),
        subject: 'chinese',
        label: item.prompt,
        state: done ? ChoiceState.correct : ChoiceState.normal,
        onTap: (done || wrong || _engine.finished) ? null : () => _pick(item),
      ),
    );
  }

  Widget _result() {
    return Column(
      children: [
        Expanded(
          child: chineseSettlement(
            key: const ValueKey('pick-settlement'),
            firstTryCorrect: _engine.won
                ? (widget.config.targets.length - _wrong.length).clamp(
                    0,
                    widget.config.targets.length,
                  )
                : 0,
            total: widget.config.targets.length,
            learnedTitle: '这一局学到了什么',
            learned: [
              for (final t in widget.config.targets)
                SettlementLearnedItem(
                  title: '「${t.prompt}」',
                  explanation: (t.hint != null && t.hint!.isNotEmpty)
                      ? t.hint!
                      : '「${t.prompt}」符合题目「${widget.question}」。',
                ),
            ],
            onReplay: () => setState(_begin),
            onForward:
                widget.onExit ?? () => Navigator.maybeOf(context)?.maybePop(),
          ),
        ),
        if (!_engine.won) const BackToLearnButton(kind: 'char'),
      ],
    );
  }
}
