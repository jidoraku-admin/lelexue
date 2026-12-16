// 复习卡界面（PH-113-b，物理-121）：逐张复习卡作答，答后立即给出原理解释。
// 结束时把每个知识点的答对数与题数交给 [onFinished]，由调用方写回 [PhysicsReviewBook]。
import 'package:material_ui/material_ui.dart';

import '../data/question_bank.dart';
import '../story/rest_reminder_banner.dart';
import 'review_session.dart';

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
    this.title = '第一章 复习',
  });

  final String title;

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
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          const RestReminderBanner(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: widget.session.isEmpty
                  ? const Text('今天没有需要复习的知识点。')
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
          '复习卡 ${_card + 1} / ${widget.session.cards.length}：${card.title}',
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
            '${ok ? '回答正确。' : '再想想。'}${item.explanation}',
            key: const Key('review-explanation'),
            style: TextStyle(color: ok ? Colors.green[800] : Colors.red[800]),
          ),
        const Spacer(),
        if (chosen != null)
          FilledButton(
            key: const Key('review-next'),
            onPressed: _next,
            child: const Text('下一题'),
          ),
      ],
    );
  }

  Widget _summary() {
    final cards = widget.session.cards;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('复习完成'),
        for (var i = 0; i < cards.length; i++)
          Text('${cards[i].title}：答对 ${_correct[i]} / ${cards[i].items.length}'),
        if (_wrong.isNotEmpty)
          FilledButton(
            key: const Key('review-recycle'),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => ReviewRecyclePage(items: List.of(_wrong)),
            )),
            child: Text('错题回收小关（${_wrong.length} 题）'),
          ),
      ],
    );
  }
}

/// 错题回收小关（PH-IN-18，依 PH-RV-106）：把本次答错的题集中重闯一遍。
/// 不计分、不扣血、无倒计时；答错只给原理解释，可继续下一题。
class ReviewRecyclePage extends StatefulWidget {
  const ReviewRecyclePage({super.key, required this.items});

  final List<BankItem> items;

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
      appBar: AppBar(title: const Text('错题回收小关')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: done ? _done() : _question(context),
      ),
    );
  }

  Widget _done() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('回收完成：${widget.items.length} 题里答对 $_right 题。',
              key: const Key('recycle-done')),
          const Text('答错的题，解释里的道理再看一遍，下次就稳了。'),
        ],
      );

  Widget _question(BuildContext context) {
    final item = widget.items[_index];
    final chosen = _chosen;
    final ok = chosen != null && item.judgeChoice(chosen);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('第 ${_index + 1} / ${widget.items.length} 题',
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
          Text('${ok ? '回答正确。' : '再想想。'}${item.explanation}',
              key: const Key('recycle-explanation')),
        const Spacer(),
        if (chosen != null)
          FilledButton(
            key: const Key('recycle-next'),
            onPressed: () => setState(() {
              _chosen = null;
              _index++;
            }),
            child: const Text('下一题'),
          ),
      ],
    );
  }
}
