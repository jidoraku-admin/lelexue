/// 考题通用渲染（S-82-b）：选择、判断、填空、排序、配对；其他题型由 builder 注入。
/// 约定：order 题 options 为各片段，答案为按顺序拼接（无分隔）的单个串；
/// match 题 options 与 answers 都是「左|右」形式的对，选项里的右侧集合即候选。
/// 作答中只回传所选答案，不显示任何对错信息。
library exam_question_view;

import 'package:material_ui/material_ui.dart';

import '../exam_models.dart';

/// 学科特殊题型注入：返回 null 表示不处理，回退到通用渲染。
typedef ExamQuestionBuilder = Widget? Function(
    BuildContext context, ExamQuestion q, List<String> given, ValueChanged<List<String>> onChanged);

class ExamQuestionView extends StatelessWidget {
  const ExamQuestionView({
    super.key,
    required this.question,
    required this.given,
    required this.onChanged,
    this.builder,
  });

  final ExamQuestion question;
  final List<String> given;
  final ValueChanged<List<String>> onChanged;
  final ExamQuestionBuilder? builder;

  @override
  Widget build(BuildContext context) {
    final custom = builder?.call(context, question, given, onChanged);
    final Widget body = custom ??
        switch (question.kind) {
          'judge' => _choices(question.options.isEmpty ? const ['对', '错'] : question.options),
          'fill' => _Fill(key: ValueKey('fill-${question.id}'), given: given, onChanged: onChanged),
          'order' => _Order(question: question, given: given, onChanged: onChanged),
          'match' => _Match(question: question, given: given, onChanged: onChanged),
          _ => _choices(question.options),
        };
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(question.prompt, key: const Key('exam-prompt'), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        body,
      ]),
    );
  }

  Widget _choices(List<String> options) => Column(children: [
        for (var i = 0; i < options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              width: double.infinity,
              child: _ChoiceButton(
                key: Key('exam-option-$i'),
                label: options[i],
                selected: given.length == 1 && given.first == options[i],
                onTap: () => onChanged([options[i]]),
              ),
            ),
          ),
      ]);
}

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({super.key, required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: selected ? cs.primaryContainer : cs.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(children: [
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(label)),
          ]),
        ),
      ),
    );
  }
}

class _Fill extends StatefulWidget {
  const _Fill({super.key, required this.given, required this.onChanged});
  final List<String> given;
  final ValueChanged<List<String>> onChanged;
  @override
  State<_Fill> createState() => _FillState();
}

class _FillState extends State<_Fill> {
  late final TextEditingController _c = TextEditingController(text: widget.given.isEmpty ? '' : widget.given.first);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        key: const Key('exam-fill'),
        controller: _c,
        decoration: const InputDecoration(border: OutlineInputBorder(), hintText: '在这里写答案'),
        onChanged: (v) => widget.onChanged(v.trim().isEmpty ? const [] : [v]),
      );
}

class _Order extends StatelessWidget {
  const _Order({required this.question, required this.given, required this.onChanged});
  final ExamQuestion question;
  final List<String> given;
  final ValueChanged<List<String>> onChanged;

  // 已选序列只存成拼接串，按选项前缀反推下标；选项互不为前缀的常规题可准确还原。
  List<int> _picked() {
    if (given.isEmpty) return const [];
    var rest = given.first;
    final used = <int>[];
    outer:
    while (rest.isNotEmpty) {
      for (var i = 0; i < question.options.length; i++) {
        if (used.contains(i)) continue;
        if (rest.startsWith(question.options[i])) {
          used.add(i);
          rest = rest.substring(question.options[i].length);
          continue outer;
        }
      }
      break;
    }
    return used;
  }

  void _set(List<int> idx) => onChanged(idx.isEmpty ? const [] : [idx.map((i) => question.options[i]).join()]);

  @override
  Widget build(BuildContext context) {
    final picked = _picked();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('按顺序点选：'),
      const SizedBox(height: 8),
      Container(
        key: const Key('exam-order-answer'),
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).dividerColor), borderRadius: BorderRadius.circular(12)),
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          for (final i in picked)
            InputChip(label: Text(question.options[i]), onDeleted: () => _set([...picked]..remove(i))),
        ]),
      ),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < question.options.length; i++)
          if (!picked.contains(i))
            ActionChip(
              key: Key('exam-order-$i'),
              label: Text(question.options[i]),
              onPressed: () => _set([...picked, i]),
            ),
      ]),
    ]);
  }
}

class _Match extends StatelessWidget {
  const _Match({required this.question, required this.given, required this.onChanged});
  final ExamQuestion question;
  final List<String> given;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    final lefts = <String>[];
    final rights = <String>[];
    for (final o in question.options) {
      final p = o.split('|');
      if (p.length != 2) continue;
      if (!lefts.contains(p[0])) lefts.add(p[0]);
      if (!rights.contains(p[1])) rights.add(p[1]);
    }
    final chosen = <String, String>{
      for (final g in given)
        if (g.split('|').length == 2) g.split('|')[0]: g.split('|')[1],
    };
    return Column(children: [
      for (var i = 0; i < lefts.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            Expanded(child: Text(lefts[i])),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButton<String>(
                key: Key('exam-match-$i'),
                isExpanded: true,
                hint: const Text('选择'),
                value: chosen[lefts[i]],
                items: [
                  for (final r in rights) DropdownMenuItem(value: r, child: Text(r, overflow: TextOverflow.ellipsis))
                ],
                onChanged: (v) {
                  if (v == null) return;
                  final next = {...chosen, lefts[i]: v};
                  onChanged([
                    for (final l in lefts)
                      if (next.containsKey(l)) '$l|${next[l]}'
                  ]);
                },
              ),
            ),
          ]),
        ),
    ]);
  }
}
