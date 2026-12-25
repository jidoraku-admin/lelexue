import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../content/question.dart';

/// 化学结算页：共通 [SettlementPanel]（星级随正确率、乐乐表情）＋向导一句话。
/// 面向学生只写看得懂的话，内部用语（掌握草稿、数据平台）不外露。
class ChemistryResult extends StatelessWidget {
  const ChemistryResult({
    super.key,
    required this.correct,
    required this.total,
    required this.learnedCount,
    required this.guideLine,
    this.extraLine,
    this.learned = const [],
  });

  final int correct;
  final int total;

  /// 本轮学会的知识点个数。
  final int learnedCount;
  final String guideLine;

  /// 可选的补充一句（例如最高连击）。
  final String? extraLine;

  /// 「这一局学到了什么」：本玩法已有的讲解，可点开看。
  final List<SettlementLearnedItem> learned;

  @override
  Widget build(BuildContext context) {
    void back() => Navigator.of(context).maybePop();
    return Column(
      children: [
        Expanded(
          child: SettlementPanel(
            firstTryCorrect: correct,
            total: total,
            rewardText: '本轮答对 $correct / $total',
            learned: learned,
            nextLabel: '回到课程',
            onNext: back,
          ),
        ),
        if (extraLine != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              extraLine!,
              key: const Key('quiz-learned-summary'),
              style: const TextStyle(color: LxColors.text),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Text(
            correct >= total
                ? '向导：$guideLine'
                : '向导：这次还有 ${total - correct} 处没一次答对，点开「学到了什么」看讲解，再玩一次会更稳。',
            key: const Key('guide-cleared'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: LxColors.text),
          ),
        ),
      ],
    );
  }
}

/// 把本局题目已有的讲解转成「这一局学到了什么」条目（同一题只列一次，不另写文字）。
List<SettlementLearnedItem> learnedFromQuestions(Iterable<Question> questions) {
  final seen = <String>{};
  return [
    for (final q in questions)
      if (q.explanation.isNotEmpty && seen.add(q.id))
        SettlementLearnedItem(title: q.prompt, explanation: q.explanation),
  ];
}
