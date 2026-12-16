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
  int _card = 0;
  int _question = 0;
  int _right = 0;
  int? _chosen;
  bool _reported = false;

  // 错题回收小关（PH-IN-18）：本次做错的题集中重闯一遍；只巩固，不改写调度结果。
  final List<BankItem> _wrongItems = [];
  List<BankItem> _recycle = const [];
  int _recycleIndex = 0;
  bool _inRecycle = false;

  bool get _finished => _card >= widget.session.cards.length;

  void _choose(int i) {
    if (_chosen != null) return;
    final item = _inRecycle
        ? _recycle[_recycleIndex]
        : widget.session.cards[_card].items[_question];
    setState(() {
      _chosen = i;
      if (item.judgeChoice(i)) {
        if (!_inRecycle) _right++;
      } else if (!_inRecycle) {
        _wrongItems.add(item);
      }
    });
  }

  void _startRecycle() => setState(() {
        _recycle = List.of(_wrongItems);
        _recycleIndex = 0;
        _chosen = null;
        _inRecycle = true;
      });

  void _nextRecycle() => setState(() {
        _chosen = null;
        _recycleIndex++;
      });

  void _next() {
    if (_inRecycle) return _nextRecycle();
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
                  : _inRecycle && _recycleIndex >= _recycle.length
                      ? _recycleDone()
                  : _finished && !_inRecycle
                      ? _summary()
                      : _question_(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _question_(BuildContext context) {
    final item = _inRecycle
        ? _recycle[_recycleIndex]
        : widget.session.cards[_card].items[_question];
    final chosen = _chosen;
    final ok = chosen != null && item.judgeChoice(chosen);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _inRecycle
              ? '错题回收 ${_recycleIndex + 1} / ${_recycle.length}'
              : '复习卡 ${_card + 1} / ${widget.session.cards.length}：'
                  '${widget.session.cards[_card].title}',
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
        if (_wrongItems.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('有 ${_wrongItems.length} 道题可以再试一次。'),
          FilledButton(
            key: const Key('review-recycle'),
            onPressed: _startRecycle,
            child: const Text('错题回收小关'),
          ),
        ],
      ],
    );
  }

  Widget _recycleDone() => const Text(
        '错题回收完成，这些道理已经再过了一遍。',
        key: Key('review-recycle-done'),
      );
}
