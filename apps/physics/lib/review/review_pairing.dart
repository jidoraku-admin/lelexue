// 复习配对巩固（PH-IN-81 ⑤）：把一张复习卡里的题与它的答案连起来，替代纯选择题。
// 点左边一道题，再点右边的答案；配错只提示，不扣分，不影响答对数。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'review_session.dart';
import 'review_texts.dart';

class ReviewPairing extends StatefulWidget {
  const ReviewPairing({
    super.key,
    required this.card,
    required this.texts,
    required this.onDone,
  });

  final ReviewCard card;
  final ReviewTexts texts;
  final VoidCallback onDone;

  @override
  State<ReviewPairing> createState() => _ReviewPairingState();
}

class _ReviewPairingState extends State<ReviewPairing> {
  late final List<String> _answers = [
    for (final it in widget.card.pairItems) it.options[it.correctIndex!],
  ];
  // 右侧展示顺序：与题目顺序错开（倒序），避免一眼对位。
  late final List<int> _order = [
    for (var i = _answers.length - 1; i >= 0; i--) i,
  ];
  final Set<int> _matched = {};
  int? _picked;
  bool _wrong = false;

  void _pickQuestion(int i) {
    if (_matched.contains(i)) return;
    setState(() {
      _picked = i;
      _wrong = false;
    });
  }

  void _pickAnswer(int a) {
    final q = _picked;
    if (q == null || _matched.contains(a)) return;
    setState(() {
      if (_answers[q] == _answers[a]) {
        _matched.add(q);
        _matched.add(a);
        _picked = null;
        _wrong = false;
      } else {
        _wrong = true;
      }
    });
  }

  bool get _allDone => _matched.length >= _answers.length;

  @override
  Widget build(BuildContext context) {
    final tx = widget.texts;
    final items = widget.card.pairItems;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tx.fill('pairTitle', {'title': widget.card.title}),
          key: const Key('pair-title'),
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 4),
        Text(tx['pairHint']),
        const SizedBox(height: 12),
        Expanded(
          child: SingleChildScrollView(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        _tile(
                          key: Key('pair-q-$i'),
                          text: items[i].stem,
                          done: _matched.contains(i),
                          selected: _picked == i,
                          onTap: () => _pickQuestion(i),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    children: [
                      for (final a in _order)
                        _tile(
                          key: Key('pair-a-$a'),
                          text: _answers[a],
                          done: _matched.contains(a),
                          selected: false,
                          onTap: () => _pickAnswer(a),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_wrong)
          Text(
            tx['pairWrong'],
            key: const Key('pair-wrong'),
            style: const TextStyle(color: LxColors.error),
          ),
        if (_allDone) ...[
          Text(
            tx['pairDone'],
            key: const Key('pair-done'),
            style: const TextStyle(color: LxColors.correct),
          ),
          const SizedBox(height: 8),
          LxButton.primary(
            key: const Key('pair-continue'),
            onPressed: widget.onDone,
            label: tx['pairContinue'],
          ),
        ],
      ],
    );
  }

  Widget _tile({
    required Key key,
    required String text,
    required bool done,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: done
            ? LxColors.correct.withValues(alpha: 0.15)
            : selected
            ? scheme.primaryContainer
            : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(8),
          onTap: done ? null : onTap,
          child: Padding(padding: const EdgeInsets.all(12), child: Text(text)),
        ),
      ),
    );
  }
}
