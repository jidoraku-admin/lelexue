// 复习卡界面（PH-113-b，物理-121）：逐张复习卡作答，答后立即给出原理解释。
// 结束时把每个知识点的答对数与题数交给 [onFinished]，由调用方写回 [PhysicsReviewBook]。
import 'package:material_ui/material_ui.dart';

import '../data/question_bank.dart';
import '../story/rest_reminder_banner.dart';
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
    required this.texts,
    this.title,
  });

  /// 页面标题；缺省用文案里的通用标题。
  final String? title;
  final ReviewTexts texts;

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
  bool _reported = false;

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
        _correct.add(_right);
        _card++;
        _question = 0;
        _right = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_finished && !_reported) {
      _reported = true;
      final cards = widget.session.cards;
      final results = [
        for (var i = 0; i < cards.length; i++)
          ReviewCardResult(cards[i].knowledgePointId, _correct[i], cards[i].items.length),
      ];
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onFinished(results));
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.title ?? widget.texts['title'])),
      body: Column(
        children: [
          const RestReminderBanner(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: widget.session.isEmpty
                  ? Text(widget.texts['empty'])
                  : _finished
                      ? _summary()
                      : _question_(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _question_(BuildContext context) {
    final card = widget.session.cards[_card];
    final item = card.items[_question];
    final chosen = _chosen;
    final ok = chosen != null && item.judgeChoice(chosen);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.texts.fill('cardTitle', {
            'n': _card + 1,
            'total': widget.session.cards.length,
            'title': card.title,
          }),
          key: const Key('review-card-title'),
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        Text(item.stem, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        for (var i = 0; i < item.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FilledButton.tonal(
              key: Key('review-option-$i'),
              onPressed: chosen != null ? null : () => _choose(i),
              child: Text(item.options[i]),
            ),
          ),
        if (chosen != null)
          Text(
            '${widget.texts[ok ? 'right' : 'retry']}${item.explanation}',
            key: const Key('review-explanation'),
            style: TextStyle(color: ok ? Colors.green[800] : Colors.red[800]),
          ),
        const Spacer(),
        if (chosen != null)
          FilledButton(
            key: const Key('review-next'),
            onPressed: _next,
            child: Text(widget.texts['next']),
          ),
      ],
    );
  }

  Widget _summary() {
    final cards = widget.session.cards;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.texts['finished']),
        for (var i = 0; i < cards.length; i++)
          Text(widget.texts.fill('cardResult', {
            'title': cards[i].title,
            'correct': _correct[i],
            'total': cards[i].items.length,
          })),
        if (_wrong.isNotEmpty)
          FilledButton(
            key: const Key('review-recycle'),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => ReviewRecyclePage(items: List.of(_wrong), texts: widget.texts),
            )),
            child: Text(widget.texts.fill('recycleButton', {'count': _wrong.length})),
          ),
      ],
    );
  }
}

/// 错题回收小关（PH-IN-18，依 PH-RV-106）：把本次答错的题集中重闯一遍。
/// 不计分、不扣血、无倒计时；答错只给原理解释，可继续下一题。
class ReviewRecyclePage extends StatefulWidget {
  const ReviewRecyclePage({super.key, required this.items, required this.texts});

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
    return Scaffold(
      appBar: AppBar(title: Text(widget.texts['recycleTitle'])),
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
              widget.texts.fill('recycleDone',
                  {'total': widget.items.length, 'right': _right}),
              key: const Key('recycle-done')),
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
            widget.texts.fill('recycleProgress',
                {'n': _index + 1, 'total': widget.items.length}),
            key: const Key('recycle-progress')),
        const SizedBox(height: 8),
        Text(item.stem, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        for (var i = 0; i < item.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FilledButton.tonal(
              key: Key('recycle-option-$i'),
              onPressed: chosen != null
                  ? null
                  : () => setState(() {
                        _chosen = i;
                        if (item.judgeChoice(i)) _right++;
                      }),
              child: Text(item.options[i]),
            ),
          ),
        if (chosen != null)
          Text('${widget.texts[ok ? 'right' : 'retry']}${item.explanation}',
              key: const Key('recycle-explanation')),
        const Spacer(),
        if (chosen != null)
          FilledButton(
            key: const Key('recycle-next'),
            onPressed: () => setState(() {
              _chosen = null;
              _index++;
            }),
            child: Text(widget.texts['next']),
          ),
      ],
    );
  }
}
