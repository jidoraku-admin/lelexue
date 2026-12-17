import 'package:material_ui/material_ui.dart';

import '../domain/lesson_challenge.dart';

/// 对话闯关页（EN-T-247）：角色说一句，孩子选句、选词拼句或自己拼整句来回应。
/// 答错不扣任何东西：角色追问并给提示，再试；静态、不计时、不排名（0043）。
/// 通关后给一句「你刚才用到的道理」，并回调 [onComplete]（用于点亮「闯」灯）。
class LessonChallengePage extends StatefulWidget {
  const LessonChallengePage({
    super.key,
    required this.challenge,
    required this.onComplete,
  });

  final LessonChallenge challenge;
  final Future<void> Function() onComplete;

  @override
  State<LessonChallengePage> createState() => _LessonChallengePageState();
}

class _LessonChallengePageState extends State<LessonChallengePage> {
  late final ChallengeRun _run = ChallengeRun(widget.challenge);
  final List<String> _picked = [];
  final TextEditingController _text = TextEditingController();
  bool _retry = false;
  bool _completed = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit(String input) {
    final ok = _run.submit(input);
    setState(() {
      _retry = !ok;
      if (ok) {
        _picked.clear();
        _text.clear();
      }
    });
    if (ok && _run.finished && !_completed) {
      _completed = true;
      widget.onComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('对话闯关 Lesson ${widget.challenge.lessonNumber}'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: _run.finished ? _done() : _turn(_run.current!),
        ),
      ),
    );
  }

  Widget _done() => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      const Icon(Icons.lightbulb, size: 64, color: Colors.amber),
      const SizedBox(height: 12),
      const Text(
        '闯关成功，「闯」灯亮了！',
        key: Key('challenge-done'),
        style: TextStyle(fontSize: 20),
      ),
      const SizedBox(height: 16),
      const Text('你刚才用到的道理', style: TextStyle(fontSize: 16)),
      const SizedBox(height: 4),
      Text(
        widget.challenge.takeaway,
        key: const Key('challenge-takeaway'),
        style: const TextStyle(fontSize: 18),
      ),
      const SizedBox(height: 24),
      FilledButton(
        key: const Key('challenge-back'),
        onPressed: () => Navigator.of(context).maybePop(),
        child: const Text('回到课页'),
      ),
    ],
  );

  Widget _turn(ChallengeTurn t) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          _run.recycling
              ? '错题回收小关：第 ${_run.index + 1} / ${_run.total} 句（再试一次刚才没说准的句子）'
              : '第 ${_run.index + 1} / ${_run.total} 句',
          key: const Key('challenge-progress'),
        ),
        const SizedBox(height: 8),
        SegmentedButton<ChallengeTier>(
          key: const Key('challenge-tiers'),
          segments: [
            for (final tier in ChallengeTier.values)
              ButtonSegment(value: tier, label: Text(challengeTierLabel(tier))),
          ],
          selected: {_run.tier},
          onSelectionChanged: (s) => setState(() {
            _run.tier = s.first;
            _picked.clear();
            _retry = false;
          }),
        ),
        const SizedBox(height: 16),
        Text(t.scene, key: const Key('challenge-scene')),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              t.npcLine,
              key: const Key('challenge-npc'),
              style: const TextStyle(fontSize: 20),
            ),
          ),
        ),
        if (_retry) ...[
          const SizedBox(height: 8),
          Text(
            _run.revealAnswer
                ? '对方没听清，再说一次。提示：${t.hint} 可以这样说：${t.answer}'
                : '对方没听清，再说一次。提示：${t.hint}',
            key: const Key('challenge-retry'),
          ),
        ],
        const SizedBox(height: 16),
        switch (_run.tier) {
          ChallengeTier.basic => _basic(t),
          ChallengeTier.standard => _standard(t),
          ChallengeTier.advanced => _advanced(),
        },
      ],
    );
  }

  Widget _basic(ChallengeTurn t) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final o in t.basicOptions(_run.index))
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: FilledButton.tonal(
            key: ValueKey<String>('option-$o'),
            style: FilledButton.styleFrom(minimumSize: const Size(120, 48)),
            onPressed: () => _submit(o),
            child: Text(o, style: const TextStyle(fontSize: 16)),
          ),
        ),
    ],
  );

  Widget _standard(ChallengeTurn t) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        _picked.isEmpty ? '点词块拼成一句' : _picked.join(' '),
        key: const Key('challenge-built'),
        style: const TextStyle(fontSize: 18),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final w in t.wordBank())
            if (!_picked.contains(w))
              ActionChip(
                key: ValueKey<String>('word-$w'),
                label: Text(w, style: const TextStyle(fontSize: 16)),
                onPressed: () => setState(() => _picked.add(w)),
              ),
        ],
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          TextButton(
            key: const Key('challenge-undo'),
            onPressed: _picked.isEmpty
                ? null
                : () => setState(_picked.removeLast),
            child: const Text('撤回一词'),
          ),
          const SizedBox(width: 8),
          FilledButton(
            key: const Key('challenge-send'),
            onPressed: _picked.isEmpty
                ? null
                : () => _submit(_picked.join(' ')),
            child: const Text('说出这句'),
          ),
        ],
      ),
    ],
  );

  Widget _advanced() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        key: const Key('challenge-input'),
        controller: _text,
        decoration: const InputDecoration(labelText: '自己拼出整句'),
        onSubmitted: _submit,
      ),
      const SizedBox(height: 8),
      FilledButton(
        key: const Key('challenge-send'),
        onPressed: () => _submit(_text.text),
        child: const Text('说出这句'),
      ),
    ],
  );
}
