// CH-66-e：汉字工坊（第一单元样板）。
// 先自选三档（不排名、不影响星级），再按偏旁拆合造字；答错不扣分，本题队尾再来；
// 收尾给一句「你刚才用到的道理」。不用倒计时、扣血、公开排行（0043 视觉健康）。

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart'
    show
        ChoiceState,
        ChoiceTile,
        LessonScaffold,
        LxButton,
        LxCard,
        LxColors,
        SettlementLearnedItem,
        SettlementPanel;

import '../domain/radical_pick_session.dart';
import '../domain/workshop.dart';
import '../feedback_entry.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

class WorkshopPage extends StatefulWidget {
  const WorkshopPage({
    super.key,
    required this.config,
    required this.lessonTitle,
    this.onExit,
    this.onComplete,
  });

  final RadicalPickConfig config;
  final String lessonTitle;
  final VoidCallback? onExit;

  /// 通关时回调一次，供入口写 `lesson<N>.workshop`。
  final VoidCallback? onComplete;

  @override
  State<WorkshopPage> createState() => _WorkshopPageState();
}

class _WorkshopPageState extends State<WorkshopPage> {
  WorkshopTier? _tier;
  RadicalPickSession? _session;
  final _used = <String>[];
  final _wrong = <String>{};
  List<RadicalQuestion> _pool = const [];
  bool _recycle = false;
  String _feedback = '看偏旁，点选带这个偏旁的字';

  void _start(WorkshopTier t) {
    _pool = workshopQuestionsFor(t, widget.config.questions);
    _begin(_pool, tier: t, recycle: false);
  }

  /// 错题回收小关：只重做本关答错过的题，不再回调通关。
  void _startRecycle() {
    final qs = workshopRecycleQuestions(_pool, _wrong);
    if (qs.isEmpty) return;
    _begin(qs, tier: _tier, recycle: true);
  }

  void _begin(
    List<RadicalQuestion> qs, {
    required WorkshopTier? tier,
    required bool recycle,
  }) {
    final cfg = RadicalPickConfig(
      questions: qs,
      onAnswer: widget.config.onAnswer,
    );
    setState(() {
      _tier = tier;
      _recycle = recycle;
      _session = RadicalPickSession(cfg, requeueOnWrong: true);
      _used.clear();
      _wrong.clear();
      _feedback = '看偏旁，点选带这个偏旁的字';
    });
  }

  void _pick(int i) {
    final s = _session!;
    final asked = s.current!;
    setState(() {
      switch (s.pick(i)) {
        case RadicalOutcome.correct:
          _used.add(asked.radical);
          _feedback = s.isComplete ? '工坊的活干完啦！' : '造好了，下一件！';
        case RadicalOutcome.wrong:
          _wrong.add(asked.answer.id);
          _feedback = '再想想，这件还会再来一次';
      }
    });
    if (s.isComplete && !_recycle) widget.onComplete?.call();
  }

  @override
  Widget build(BuildContext context) {
    final s = _session;
    final q = s?.current;
    return LessonScaffold(
      subject: 'chinese',
      title: '汉字工坊 · ${widget.lessonTitle}',
      report: chineseReportButton(
        targetId: 'workshop',
        kind: FeedbackTargetKind.game,
      ),
      phase: 2, // 汉字工坊是「闯」
      step: s?.solvedCount ?? 0,
      total: s?.total ?? 0,
      onClose: widget.onExit ?? () => Navigator.maybeOf(context)?.maybePop(),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: s == null
              ? Column(
                  key: const ValueKey('workshop-tiers'),
                  children: [
                    const Text(
                      '小芽开工坊啦！选一档，自己决定难度：',
                      style: TextStyle(color: LxColors.text),
                    ),
                    const SizedBox(height: 16),
                    for (final t in WorkshopTier.values)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: LxButton.primary(
                          key: ValueKey('tier-${t.name}'),
                          label: workshopTierLabel(t),
                          onPressed: () => _start(t),
                        ),
                      ),
                  ],
                )
              : Column(
                  children: [
                    Text(
                      '已完成 ${s.solvedCount} / ${s.total}',
                      key: const ValueKey('workshop-progress'),
                      style: const TextStyle(color: LxColors.text),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _feedback,
                      key: const ValueKey('workshop-feedback'),
                      style: const TextStyle(color: LxColors.text),
                    ),
                    const SizedBox(height: 24),
                    if (q != null) ...[
                      Text(
                        q.radical,
                        key: const ValueKey('workshop-radical'),
                        style: const TextStyle(
                          fontSize: 48,
                          color: LxColors.text,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        alignment: WrapAlignment.center,
                        children: [
                          for (var i = 0; i < q.options.length; i++)
                            SizedBox(
                              width: 104,
                              child: ChoiceTile(
                                key: ValueKey(
                                  'workshop-option-${q.options[i].id}',
                                ),
                                subject: 'chinese',
                                label: q.options[i].prompt,
                                state:
                                    _tier == WorkshopTier.basic &&
                                        q.options[i].id == q.answer.id
                                    ? ChoiceState.selected
                                    : ChoiceState.normal,
                                onTap: () => _pick(i),
                              ),
                            ),
                        ],
                      ),
                    ] else ...[
                      LxCard(
                        key: const ValueKey('workshop-principle'),
                        child: Text(
                          '你刚才用到的道理：${workshopPrinciple(_used)}',
                          style: const TextStyle(
                            fontSize: 20,
                            color: LxColors.text,
                          ),
                        ),
                      ),
                      if (_wrong.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        LxButton.secondary(
                          key: const ValueKey('workshop-recycle'),
                          label: '错题回收小关（${_wrong.length} 道）',
                          onPressed: _startRecycle,
                        ),
                      ],
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 480,
                        child: SettlementPanel(
                          key: const ValueKey('workshop-settlement'),
                          completed: true,
                          firstTryCorrect: (s.total - _wrong.length).clamp(
                            0,
                            s.total,
                          ),
                          total: s.total,
                          learned: [
                            for (final r in _used.toSet())
                              SettlementLearnedItem(
                                title: '偏旁「$r」',
                                explanation: '带有偏旁「$r」的字，意思常和它有关。',
                              ),
                          ],
                          onReplay: () => setState(() {
                            _session = null;
                            _tier = null;
                            _recycle = false;
                            _used.clear();
                            _wrong.clear();
                          }),
                          onNext:
                              widget.onExit ??
                              () => Navigator.maybeOf(context)?.maybePop(),
                          onBackToLesson:
                              widget.onExit ??
                              () => Navigator.maybeOf(context)?.maybePop(),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
