import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/choose_question.dart';
import '../domain/first_outpost.dart';
import 'english_settlement.dart';

/// 首个据点界面（WBS 4.3，英语-16）：把 [FirstOutpostSession] 接到界面。
///
/// 选最易的一题；答错后高亮正确项，第 2 次答错后只剩两个选项；
/// 答对后点亮据点并由小乐喝彩，回调 [onLit]。
class FirstOutpostPage extends StatefulWidget {
  const FirstOutpostPage({
    super.key,
    required this.questions,
    this.onLit,
    this.clock,
  });

  final List<ChooseQuestion> questions;

  /// 据点点亮后回调。
  final void Function(FirstOutpostSession session)? onLit;

  /// 返回自进入起已用秒数；默认用 Stopwatch。测试可注入。
  final int Function()? clock;

  @override
  State<FirstOutpostPage> createState() => _FirstOutpostPageState();
}

class _FirstOutpostPageState extends State<FirstOutpostPage> {
  FirstOutpostSession? _session;
  final Stopwatch _watch = Stopwatch()..start();
  int _lastSeconds = 0;

  @override
  void initState() {
    super.initState();
    final q = pickEasiestWord(widget.questions);
    if (q != null) _session = FirstOutpostSession(q);
  }

  int _now() => widget.clock?.call() ?? _watch.elapsed.inSeconds;

  void _choose(int index) {
    final s = _session!;
    final now = _now();
    final used = now - _lastSeconds;
    _lastSeconds = now;
    setState(() => s.submit(index, seconds: used));
    if (s.lit) widget.onLit?.call(s);
  }

  @override
  Widget build(BuildContext context) {
    final s = _session;
    if (s == null) {
      return const Center(child: Text('暂无可用题目', key: Key('fo-empty')));
    }
    if (s.lit) {
      // 统一结算页：只有一题，首次答对记满星依据。
      final lq = s.question;
      return EnglishSettlement(
        key: const Key('fo-lit'),
        firstTryCorrect: s.attempts == 1 ? 1 : 0,
        total: 1,
        learned: [
          SettlementLearnedItem(
            title: lq.options[lq.answerIndex],
            explanation: lq.explanation.isEmpty
                ? '${lq.options[lq.answerIndex]}：${lq.stem}'
                : lq.explanation,
          ),
        ],
        onReplay: () => Navigator.of(context).maybePop(),
        onBack: () => Navigator.of(context).maybePop(),
      );
    }
    final q = s.question;
    final reveal = s.revealIndex;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(q.stem, key: const Key('fo-stem')),
        if (reveal != null)
          Text('提示：正确答案是「${q.options[reveal]}」', key: const Key('fo-hint')),
        for (final i in s.visibleOptions)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ChoiceTile(
              key: Key('fo-option-$i'),
              subject: 'english',
              label: q.options[i],
              onTap: () => _choose(i),
            ),
          ),
      ],
    );
  }
}
