import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/progress_store.dart';
import '../domain/progress.dart';
import '../domain/review_card.dart';
import '../domain/spaced_review.dart';
import '../domain/unit.dart';
import '../domain/unit_acceptance.dart';
import '../domain/weakness_round.dart';
import '../domain/wrong_retest.dart';
import 'dictation_page.dart';

/// 复习入口页（WBS 11.2、11.3、13.2，EN-T-212）：复习卡、错题强化补测、弱点关新题。
///
/// 补测与弱点关的作答只影响错题本（答对移出、答错加入），不记星级、不记验收。
class ReviewHubPage extends StatelessWidget {
  const ReviewHubPage({
    super.key,
    required this.unit,
    required this.progress,
    required this.store,
    this.now,
  });

  final Unit unit;
  final Progress progress;
  final ProgressStore store;
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) {
    final names = {for (final k in unit.knowledgePoints) k.id: k.name};
    final index = unit.questionIndex;
    final card = buildReviewCard(
      schedules: progress.reviews,
      today: (now ?? DateTime.now)(),
    );
    final retest = pickWrongRetest(
      book: WrongBook(progress.missed.toSet()),
      questionKnowledgePoints: {
        for (final e in index.entries)
          if (e.value.knowledgePointId != null)
            e.key: e.value.knowledgePointId!,
      },
      strengthenIds: {
        for (final r in progress.reviews)
          if (r.strengthen) r.knowledgePointId,
      },
    ).map((id) => index[id]).whereType<Question>().toList();

    // 弱点关：以验收补救清单里的题为「已出过的原题」，只出同知识点的其他题。
    final failedQs = [
      for (final id in progress.acceptanceRemediation)
        if (index[id] != null) index[id]!,
    ];
    final weak = failedQs.isEmpty
        ? const <Question>[]
        : generateWeaknessRound(
            unit: unit,
            paper: AcceptancePaper(unit: unit.code, questions: failedQs),
            result: AcceptanceResult(
              correct: 0,
              total: failedQs.length,
              failedKnowledgePointIds: {
                for (final q in failedQs)
                  if (q.knowledgePointId != null) q.knowledgePointId!,
              }.toList(),
            ),
          ).questions;

    return Scaffold(
      appBar: AppBar(title: Text('复习 · ${unit.code}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            key: const Key('review-card'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('复习卡', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  if (card.isEmpty)
                    const Text('今天没有到期的复习。')
                  else ...[
                    for (final id in card.knowledgePointIds)
                      Text('· ${names[id] ?? id}'),
                    if (card.remaining > 0) Text('还有 ${card.remaining} 个顺延到明天'),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            key: const Key('open-retest'),
            icon: const Icon(Icons.fact_check),
            label: Text('错题强化补测（${retest.length} 题）'),
            onPressed: retest.isEmpty
                ? null
                : () =>
                      _practice(context, '错题强化补测', retest, clearOnRight: true),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            key: const Key('open-weakness'),
            icon: const Icon(Icons.flag),
            label: Text('弱点关新题（${weak.length} 题）'),
            onPressed: weak.isEmpty
                ? null
                : () => _practice(context, '弱点关', weak, clearOnRight: false),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            key: const Key('open-dictation'),
            icon: const Icon(Icons.edit),
            label: const Text('听写'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => DictationPage(unitCode: unit.code),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _practice(
    BuildContext context,
    String title,
    List<Question> questions, {
    required bool clearOnRight,
  }) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PracticeSetPage(
          title: title,
          questions: questions,
          progress: progress,
          store: store,
          clearOnRight: clearOnRight,
        ),
      ),
    );
    if (changed == true && context.mounted) Navigator.of(context).pop(true);
  }
}

/// 一组题的练习页：逐题作答，结束后更新错题本并保存（不记星级）。
class PracticeSetPage extends StatefulWidget {
  const PracticeSetPage({
    super.key,
    required this.title,
    required this.questions,
    required this.progress,
    required this.store,
    required this.clearOnRight,
  });

  final String title;
  final List<Question> questions;
  final Progress progress;
  final ProgressStore store;

  /// 答对是否从错题本移除（补测为是；弱点关新题不在错题本，仅答错时加入）。
  final bool clearOnRight;

  @override
  State<PracticeSetPage> createState() => _PracticeSetPageState();
}

class _PracticeSetPageState extends State<PracticeSetPage> {
  int _i = 0;
  final List<String> _right = [];
  final List<String> _wrong = [];
  bool _done = false;

  Future<void> _pick(int option) async {
    final q = widget.questions[_i];
    (option == q.answer ? _right : _wrong).add(q.id);
    if (_i + 1 < widget.questions.length) {
      setState(() => _i++);
      return;
    }
    if (widget.clearOnRight) widget.progress.clearMissed(_right);
    widget.progress.addMissed(_wrong);
    await widget.store.save(widget.progress);
    if (mounted) setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_done) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('完成！答对 ${_right.length} / ${widget.questions.length}'),
              const SizedBox(height: 12),
              LxButton.primary(
                key: const Key('practice-done'),
                label: '返回',
                expand: false,
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
        ),
      );
    }
    final q = widget.questions[_i];
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(q.prompt, key: const Key('practice-prompt')),
            const SizedBox(height: 12),
            for (var i = 0; i < q.options.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: LxButton.secondary(
                  key: Key('practice-option-$i'),
                  label: q.options[i],
                  onPressed: () => _pick(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
