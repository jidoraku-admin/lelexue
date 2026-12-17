// CH-66-e：汉字工坊（第一单元样板）。
// 先自选三档（不排名、不影响星级），再按偏旁拆合造字；答错不扣分，本题队尾再来；
// 收尾给一句「你刚才用到的道理」。不用倒计时、扣血、公开排行（0043 视觉健康）。

import 'package:material_ui/material_ui.dart';

import '../domain/radical_pick_session.dart';
import '../domain/workshop.dart';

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
  // 本轮答错的题（按偏旁去重，保序），通关后可进「错题回收小关」。
  final _missed = <RadicalQuestion>[];
  bool _recovering = false;
  String _feedback = '看偏旁，点选带这个偏旁的字';

  void _start(WorkshopTier t) {
    final cfg = RadicalPickConfig(
      questions: workshopQuestionsFor(t, widget.config.questions),
      onAnswer: widget.config.onAnswer,
    );
    setState(() {
      _tier = t;
      _session = RadicalPickSession(cfg, requeueOnWrong: true);
      _used.clear();
      _missed.clear();
      _recovering = false;
    });
  }

  /// 错题回收小关：只重练本轮答错的题，不再上报通关，不计星、不排名。
  void _recover() {
    final qs = List<RadicalQuestion>.of(_missed);
    setState(() {
      _recovering = true;
      _missed.clear();
      _used.clear();
      _session = RadicalPickSession(
        RadicalPickConfig(questions: qs, onAnswer: widget.config.onAnswer),
        requeueOnWrong: true,
      );
      _feedback = '错题回收：把刚才卡住的再造一遍';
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
          if (!_missed.any((m) => m.radical == asked.radical)) {
            _missed.add(asked);
          }
          _feedback = '再想想，这件还会再来一次';
      }
    });
    if (s.isComplete && !_recovering) widget.onComplete?.call();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = _session;
    final q = s?.current;
    return Scaffold(
      appBar: AppBar(
        title: Text('汉字工坊 · ${widget.lessonTitle}'),
        leading: widget.onExit == null
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: '返回',
                onPressed: widget.onExit,
              ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: s == null
              ? Column(
                  key: const ValueKey('workshop-tiers'),
                  children: [
                    const Text('小芽开工坊啦！选一档，自己决定难度：'),
                    const SizedBox(height: 16),
                    for (final t in WorkshopTier.values)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: FilledButton(
                          key: ValueKey('tier-${t.name}'),
                          onPressed: () => _start(t),
                          child: Text(workshopTierLabel(t)),
                        ),
                      ),
                  ],
                )
              : Column(
                  children: [
                    Text(
                      '已完成 ${s.solvedCount} / ${s.total}',
                      key: const ValueKey('workshop-progress'),
                    ),
                    const SizedBox(height: 4),
                    Text(_feedback, key: const ValueKey('workshop-feedback')),
                    const SizedBox(height: 24),
                    if (q != null) ...[
                      Text(
                        q.radical,
                        key: const ValueKey('workshop-radical'),
                        style: const TextStyle(fontSize: 48),
                      ),
                      const SizedBox(height: 24),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        alignment: WrapAlignment.center,
                        children: [
                          for (var i = 0; i < q.options.length; i++)
                            Material(
                              color: scheme.surfaceContainerHighest,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side:
                                    _tier == WorkshopTier.basic &&
                                        q.options[i].id == q.answer.id
                                    ? BorderSide(
                                        color: scheme.primary,
                                        width: 3,
                                      )
                                    : BorderSide.none,
                              ),
                              child: InkWell(
                                key: ValueKey(
                                  'workshop-option-${q.options[i].id}',
                                ),
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _pick(i),
                                child: SizedBox(
                                  width: 88,
                                  height: 88,
                                  child: Center(
                                    child: Text(
                                      q.options[i].prompt,
                                      style: const TextStyle(fontSize: 36),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ] else ...[
                      Card(
                        key: const ValueKey('workshop-principle'),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            '你刚才用到的道理：${workshopPrinciple(_used)}',
                            style: const TextStyle(fontSize: 20),
                          ),
                        ),
                      ),
                      if (_missed.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        FilledButton(
                          key: const ValueKey('workshop-recover'),
                          onPressed: _recover,
                          child: Text('错题回收小关（${_missed.length} 题）'),
                        ),
                      ],
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
