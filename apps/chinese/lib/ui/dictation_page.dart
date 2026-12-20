// CH-75：听写页（设计见 docs/product/chinese-dictation-and-workshop-bridge-design.md 第 1 节）。
// 每个字三步、一屏一件事：听（含该字的词，可重播）→ 写（写在自己的纸上）→ 对（翻卡自评）。
// 无计时、无分数、无正确率；不拍照、不上传；不改课星级。
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../domain/dictation_session.dart';
import '../domain/lesson_learn.dart';
import 'char_card_view.dart';

enum _Phase { listen, write, check }

class DictationPage extends StatefulWidget {
  DictationPage({
    super.key,
    required List<CharCard> cards,
    this.onSpeak,
    this.onExit,
    this.onFinished,
    this.rng,
  }) : cards = {for (final c in cards) c.char: c};

  /// 候选字卡（已按会写字筛好）；按 [pickDictationChars] 取至多 5 个。
  final Map<String, CharCard> cards;

  /// 读出一段文字（词）；为空时喇叭置灰。
  final void Function(String text)? onSpeak;
  final VoidCallback? onExit;

  /// 本组结束时回调「再看看」过的字，供错字复习存布尔标记。
  final void Function(Set<String> lookAgain)? onFinished;

  /// 单元复习传入则随机抽 5 个；课内为空，取前 5 个。
  final Random? rng;

  @override
  State<DictationPage> createState() => _DictationPageState();
}

class _DictationPageState extends State<DictationPage> {
  late final DictationSession _s = DictationSession(
    pickDictationChars(widget.cards.keys.toList(), rng: widget.rng),
  );
  _Phase _phase = _Phase.listen;
  bool _reported = false;

  String _clue(String ch) => dictationClue(ch, widget.cards[ch]!.words);

  void _answer(bool correct) {
    setState(() {
      _s.answer(correct: correct);
      _phase = _Phase.listen;
    });
    if (_s.isFinished && !_reported) {
      _reported = true;
      widget.onFinished?.call(_s.lookAgainChars);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cur = _s.current;
    return Scaffold(
      appBar: AppBar(
        title: const Text('听写'),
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
        child: cur == null ? _finished() : _step(cur),
      ),
    );
  }

  Widget _finished() => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      const Text(
        '这几个字你都认真对照过了',
        key: ValueKey('dictation-done'),
        style: TextStyle(fontSize: 20),
      ),
      const SizedBox(height: 16),
      FilledButton(
        key: const ValueKey('dictation-back'),
        onPressed: widget.onExit,
        child: const Text('回到练习'),
      ),
    ],
  );

  Widget _step(String ch) {
    final n = _s.index + 1;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '第 ${n > _s.total ? _s.total : n} 个 / 共 ${_s.total} 个',
            key: const ValueKey('dictation-index'),
          ),
          const SizedBox(height: 16),
          switch (_phase) {
            _Phase.listen => _listen(ch),
            _Phase.write => _write(),
            _Phase.check => _check(ch),
          },
        ],
      ),
    );
  }

  Widget _listen(String ch) => Column(
    children: [
      const Text('听一听，是哪个字？', style: TextStyle(fontSize: 18)),
      IconButton(
        key: const ValueKey('dictation-speak'),
        tooltip: widget.onSpeak == null ? '读音录音还没准备好' : '再听一遍',
        iconSize: 48,
        icon: const Icon(Icons.volume_up),
        onPressed: widget.onSpeak == null
            ? null
            : () => widget.onSpeak!(_clue(ch)),
      ),
      FilledButton(
        key: const ValueKey('dictation-to-write'),
        onPressed: () => setState(() => _phase = _Phase.write),
        child: const Text('听好了'),
      ),
    ],
  );

  Widget _write() => Column(
    children: [
      const Text(
        '写在你的纸上',
        key: ValueKey('dictation-write'),
        style: TextStyle(fontSize: 22),
      ),
      const SizedBox(height: 16),
      FilledButton(
        key: const ValueKey('dictation-written'),
        onPressed: () => setState(() => _phase = _Phase.check),
        child: const Text('写好了'),
      ),
    ],
  );

  Widget _check(String ch) => Column(
    children: [
      CharCardView(
        key: ValueKey('dictation-card-$ch'),
        card: widget.cards[ch]!,
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          FilledButton(
            key: const ValueKey('dictation-right'),
            onPressed: () => _answer(true),
            child: const Text('写对了'),
          ),
          OutlinedButton(
            key: const ValueKey('dictation-again'),
            onPressed: () => _answer(false),
            child: const Text('再看看'),
          ),
        ],
      ),
    ],
  );
}
