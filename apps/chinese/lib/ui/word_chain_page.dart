// CH-07-b：词语接龙界面。
//
// 挂载框架出牌（CardPlayConfig，0039 裁-3）：点手牌里含有接龙字的词语，接在上一个词后面。
// 判定由 WordChainSession（CardPlayEngine）完成，界面只渲染。

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';

import '../domain/word_chain_session.dart';
import 'learn_page.dart';

/// 自动进下一题的停留时长（测试用）。
const autoNextDelayForTest = Duration(milliseconds: 1500);

class WordChainPage extends StatefulWidget {
  const WordChainPage({
    super.key,
    required this.rounds,
    required this.onAnswer,
    this.onExit,
    this.onComplete,
  });

  final List<WordChainRound> rounds;
  final AnswerReporter onAnswer;
  final VoidCallback? onExit;

  /// 本步全部完成（通关）时回调一次，供入口记录单元进度。
  final VoidCallback? onComplete;

  @override
  State<WordChainPage> createState() => _WordChainPageState();
}

class _WordChainPageState extends State<WordChainPage> {
  static const _prompt = '点一点含有接龙字的词语';

  int _roundIndex = 0;
  late WordChainSession _session = _open();
  String _feedback = _prompt;
  bool _wrongNow = false;

  /// 本次已接完的接龙字（CH-66-b：通关小结「本次学会了」）。
  final Set<String> _learned = {};

  WordChainSession _open() =>
      WordChainSession(widget.rounds[_roundIndex], widget.onAnswer);

  bool get _last => _roundIndex + 1 >= widget.rounds.length;

  Timer? _autoNext;

  /// CH-66-b A3：接完一题后稍停即自动进下一题（「下一题」按钮保留作即时跳过）。
  static const autoNextDelay = autoNextDelayForTest;

  @override
  void dispose() {
    _autoNext?.cancel();
    super.dispose();
  }

  void _tap(int index) {
    setState(() {
      final ok = _session.play(index);
      _feedback = ok ? '接上了！' : '再看看接龙字';
      _wrongNow = !ok;
    });
    if (_session.finished) {
      _learned.add(widget.rounds[_roundIndex].start.key);
    }
    if (_session.finished && _last) widget.onComplete?.call();
    if (_session.finished && !_last) {
      final next = _roundIndex + 1;
      _autoNext?.cancel();
      _autoNext = Timer(autoNextDelay, () {
        if (mounted && _roundIndex + 1 == next) _goto(next);
      });
    }
  }

  void _goto(int roundIndex) {
    _autoNext?.cancel();
    setState(() {
      _roundIndex = roundIndex;
      _session = _open();
      _feedback = _prompt;
      _wrongNow = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final round = widget.rounds[_roundIndex];
    final done = _session.finished;
    return Scaffold(
      appBar: AppBar(
        title: const Text('词语接龙'),
        leading: widget.onExit == null
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: '返回',
                onPressed: widget.onExit,
              ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '第 ${_roundIndex + 1}/${widget.rounds.length} 题 · 接龙字「${round.start.key}」',
              key: const ValueKey('chain-title'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (round.hint.isNotEmpty) Text(round.hint),
            const SizedBox(height: 12),
            Text(
              '当前词语：${_session.top.item.prompt}',
              key: const ValueKey('chain-top'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(_feedback, key: const ValueKey('chain-feedback')),
            if (_wrongNow) const BackToLearnButton(kind: 'word'),
            Text(
              '接错 ${_session.mistakes} 次',
              key: const ValueKey('chain-mistakes'),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (var i = 0; i < _session.hand.length; i++)
                  ElevatedButton(
                    key: ValueKey('chain-card-${_session.hand[i].item.id}'),
                    onPressed: done ? null : () => _tap(i),
                    child: Text(
                      _session.hand[i].item.prompt,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
              ],
            ),
            const Spacer(),
            if (done)
              Column(
                children: [
                  const Text('这一题接完了！', key: ValueKey('chain-done')),
                  if (_last)
                    Text(
                      '本次学会了：${_learned.map((k) => '「$k」').join()}的词语接龙',
                      key: const ValueKey('chain-learned'),
                    ),
                  const SizedBox(height: 8),
                  _last
                      ? ElevatedButton(
                          key: const ValueKey('chain-restart'),
                          onPressed: () {
                            _learned.clear();
                            _goto(0);
                          },
                          child: const Text('全部完成，再玩一次'),
                        )
                      : ElevatedButton(
                          key: const ValueKey('chain-next'),
                          onPressed: () => _goto(_roundIndex + 1),
                          child: const Text('下一题'),
                        ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
