// 复习卡界面（PH-113-b，物理-121）：逐张复习卡作答，答后立即给出原理解释。
// 结束时把每个知识点的答对数与题数交给 [onFinished]，由调用方写回 [PhysicsReviewBook]。
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/question_bank.dart';
import '../feedback_entry.dart';
import '../physics_settlement.dart';
import '../story/rest_reminder_banner.dart';
import 'review_pairing.dart';
import 'review_session.dart';
import 'review_texts.dart';

/// 一张复习卡的结果。
class ReviewCardResult {
  const ReviewCardResult(this.knowledgePointId, this.correct, this.total);

  final String knowledgePointId;
  final int correct;
  final int total;
}

class ReviewPage extends StatefulWidget {
  const ReviewPage({
    super.key,
    required this.session,
    required this.onFinished,
    this.title,
    this.texts,
  });

  /// 标题；为空时用文案里的默认标题。
  final String? title;

  /// 界面文案（测试注入）；为空时读 data/review-ui.json。
  final ReviewTexts? texts;

  final ReviewSession session;
  final void Function(List<ReviewCardResult> results) onFinished;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  final List<int> _correct = [];
  final List<BankItem> _wrong = [];
  int _card = 0;
  int _question = 0;
  int _right = 0;
  int? _chosen;
  bool _pairing = false;
  bool _reported = false;
  ReviewTexts? _texts;

  @override
  void initState() {
    super.initState();
    _texts = widget.texts;
    if (_texts == null) {
      loadReviewTexts().then((t) {
        if (mounted) setState(() => _texts = t);
      }, onError: (Object _) {});
    }
  }

  bool get _finished => _card >= widget.session.cards.length;

  void _choose(int i) {
    if (_chosen != null) return;
    final item = widget.session.cards[_card].items[_question];
    setState(() {
      _chosen = i;
      if (item.judgeChoice(i)) {
        _right++;
      } else {
        _wrong.add(item);
      }
    });
  }

  void _next() {
    final card = widget.session.cards[_card];
    setState(() {
      _chosen = null;
      if (_question + 1 < card.items.length) {
        _question++;
      } else {
        // 一张卡的题答完，先做一轮配对巩固，再进下一张卡。
        _correct.add(_right);
        _pairing = true;
      }
    });
  }

  void _pairDone() {
    setState(() {
      _pairing = false;
      _card++;
      _question = 0;
      _right = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_finished && !_reported) {
      _reported = true;
      final cards = widget.session.cards;
      final results = [
        for (var i = 0; i < cards.length; i++)
          ReviewCardResult(
            cards[i].knowledgePointId,
            _correct[i],
            cards[i].items.length,
          ),
      ];
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => widget.onFinished(results),
      );
    }
    final tx = _texts;
    if (tx == null) {
      return LessonScaffold(
        subject: 'physics',
        title: widget.title ?? '',
        phase: 1,
        showPhases: false,
        backArrow: true,
        onClose: () => Navigator.of(context).maybePop(),
        body: const SizedBox.shrink(),
      );
    }
    return LessonScaffold(
      subject: 'physics',
      title: widget.title ?? tx['title'],
      phase: 1,
      showPhases: false,
      backArrow: true,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'review',
        kind: FeedbackTargetKind.game,
      ),
      body: Column(
        children: [
          const RestReminderBanner(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: widget.session.isEmpty
                  ? Text(tx['empty'])
                  : _finished
                  ? _summary(tx)
                  : _pairing
                  ? ReviewPairing(
                      key: ValueKey('review-pairing-$_card'),
                      card: widget.session.cards[_card],
                      texts: tx,
                      onDone: _pairDone,
                    )
                  : _question_(context, tx),
            ),
          ),
        ],
      ),
    );
  }

  Widget _question_(BuildContext context, ReviewTexts tx) {
    final card = widget.session.cards[_card];
    final item = card.items[_question];
    final chosen = _chosen;
    final ok = chosen != null && item.judgeChoice(chosen);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReviewDueBar(
            subject: 'physics',
            count: widget.session.cards.length,
            position: _card + 1,
          ),
          const SizedBox(height: 12),
          ReviewItemCard(
            subject: 'physics',
            title: tx.fill('cardTitle', {
              'n': _card + 1,
              'total': widget.session.cards.length,
              'title': card.title,
            }),
            child: Text(item.stem, style: Theme.of(context).textTheme.titleMedium),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < item.options.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LxButton.secondary(
                key: Key('review-option-$i'),
                onPressed: chosen != null ? null : () => _choose(i),
                label: item.options[i],
              ),
            ),
          if (chosen != null)
            Text(
              '${ok ? tx['right'] : tx['wrong']}${item.explanation}',
              key: const Key('review-explanation'),
              style: TextStyle(color: ok ? LxColors.correct : LxColors.error),
            ),
          if (chosen != null) ...[
            const SizedBox(height: 16),
            LxButton.primary(
              key: const Key('review-next'),
              onPressed: _next,
              label: tx['next'],
            ),
          ],
        ],
      ),
    );
  }

  Widget _summary(ReviewTexts tx) {
    final cards = widget.session.cards;
    // PH-IN-83：复习完成页换成统一结算页（乐乐、星级随首次正确率、回到课、学到的内容可点开）。
    final results = <bool>[
      for (var i = 0; i < cards.length; i++)
        for (var j = 0; j < cards[i].items.length; j++) j < _correct[i],
    ];
    final learned = [
      for (final c in cards)
        if (c.items.isNotEmpty)
          SettlementLearnedItem(
            title: c.title,
            explanation: c.items.first.explanation,
          ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < cards.length; i++)
          Text(
            tx.fill('cardResult', {
              'title': cards[i].title,
              'correct': _correct[i],
              'total': cards[i].items.length,
            }),
          ),
        if (_wrong.isNotEmpty)
          LxButton.primary(
            key: const Key('review-recycle'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    ReviewRecyclePage(items: List.of(_wrong), texts: tx),
              ),
            ),
            label: tx.fill('recycleEntry', {'n': _wrong.length}),
          ),
        Expanded(
          child: PhysicsSettlement(
            results: results,
            learned: learned,
            summaryLine: tx['done'],
            backAsLink: true,
            onNext: () => Navigator.of(context).maybePop(),
            nextLabel: '完成',
          ),
        ),
      ],
    );
  }
}

/// 错题回收小关（PH-IN-18，依 PH-RV-106）：把本次答错的题集中重闯一遍。
/// 不计分、不扣血、无倒计时；答错只给原理解释，可继续下一题。
class ReviewRecyclePage extends StatefulWidget {
  const ReviewRecyclePage({
    super.key,
    required this.items,
    required this.texts,
  });

  final List<BankItem> items;
  final ReviewTexts texts;

  @override
  State<ReviewRecyclePage> createState() => _ReviewRecyclePageState();
}

class _ReviewRecyclePageState extends State<ReviewRecyclePage> {
  int _index = 0;
  int _right = 0;
  int? _chosen;

  @override
  Widget build(BuildContext context) {
    final done = _index >= widget.items.length;
    return LessonScaffold(
      subject: 'physics',
      title: widget.texts['recycleTitle'],
      phase: 1,
      showPhases: false,
      backArrow: true,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'review_recycle',
        kind: FeedbackTargetKind.game,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: done ? _done() : _question(context),
      ),
    );
  }

  Widget _done() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        widget.texts.fill('recycleDone', {
          'total': widget.items.length,
          'right': _right,
        }),
        key: const Key('recycle-done'),
      ),
      Text(widget.texts['recycleHint']),
    ],
  );

  Widget _question(BuildContext context) {
    final item = widget.items[_index];
    final chosen = _chosen;
    final ok = chosen != null && item.judgeChoice(chosen);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.texts.fill('recycleProgress', {
            'n': _index + 1,
            'total': widget.items.length,
          }),
          key: const Key('recycle-progress'),
        ),
        const SizedBox(height: 8),
        Text(item.stem, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        for (var i = 0; i < item.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: LxButton.secondary(
              key: Key('recycle-option-$i'),
              onPressed: chosen != null
                  ? null
                  : () => setState(() {
                      _chosen = i;
                      if (item.judgeChoice(i)) _right++;
                    }),
              label: item.options[i],
            ),
          ),
        if (chosen != null)
          Text(
            '${ok ? widget.texts['right'] : widget.texts['wrong']}${item.explanation}',
            key: const Key('recycle-explanation'),
          ),
        const Spacer(),
        if (chosen != null)
          LxButton.primary(
            key: const Key('recycle-next'),
            onPressed: () => setState(() {
              _chosen = null;
              _index++;
            }),
            label: widget.texts['next'],
          ),
      ],
    );
  }
}
