import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../content/question.dart';

/// 化学结算页：版面用共用 [SettlementLayout]（宽屏左边乐乐＋星级，右边「这一局的错题」；窄屏单列），
/// 按钮用 [LessonBottomBar] 固定在底栏：没到 1★ 主按钮是「再练一组」，到了是「下一步」。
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
    this.onReplay,
    this.onNext,
    this.nextLabel = '回到课程',
    this.reviewLabel,
  });

  final int correct;
  final int total;

  /// 本轮学会的知识点个数。
  final int learnedCount;
  final String guideLine;

  /// 可选的补充一句（例如最高连击）。
  final String? extraLine;

  /// 「这一局的错题」：只列首次答错的题和对应讲解（已有讲解，不另写）。
  final List<SettlementLearnedItem> learned;

  /// 再练一组；为空时「再练一组」退回课页（由课页重新进入）。
  final VoidCallback? onReplay;

  /// 前进（下一步／回到课）；为空时回上一页。
  final VoidCallback? onNext;
  final String nextLabel;

  /// 没到 1★ 时顶部奖励位写「还要再练：xxx」。
  final String? reviewLabel;

  @override
  Widget build(BuildContext context) {
    void back() => Navigator.of(context).maybePop();
    final reached = settlementStars(correct, total) >= 1;
    return ChemSettlementScaffold(
      firstTryCorrect: correct,
      total: total,
      learned: learned,
      learnedTitle: '这一局的错题',
      rewardText: reached ? null : (reviewLabel ?? '还要再练一组'),
      reached: reached,
      replay: (
        label: reached ? '再玩一组' : '再练一组',
        key: const Key('chem-replay'),
        onTap: onReplay ?? back,
      ),
      forward: (
        label: nextLabel,
        key: const Key('chem-settlement-next'),
        onTap: onNext ?? back,
      ),
      note: [
        if (extraLine != null)
          Text(
            extraLine!,
            key: const Key('quiz-learned-summary'),
            style: const TextStyle(color: LxColors.text),
          ),
        Text(
          correct >= total
              ? '向导：$guideLine'
              : '向导：这次还有 ${total - correct} 处没一次答对，点开「这一局的错题」看讲解，再练一组会更稳。',
          key: const Key('guide-cleared'),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, color: LxColors.text),
        ),
      ],
    );
  }
}

/// 化学各结算共用的外壳：[SettlementLayout] + 小字 + 固定底栏 [LessonBottomBar]。
class ChemSettlementScaffold extends StatelessWidget {
  const ChemSettlementScaffold({
    super.key,
    required this.firstTryCorrect,
    required this.total,
    required this.learned,
    required this.learnedTitle,
    required this.rewardText,
    required this.reached,
    required this.replay,
    required this.forward,
    this.note = const [],
  });

  final int firstTryCorrect;
  final int total;
  final List<SettlementLearnedItem> learned;
  final String learnedTitle;
  final String? rewardText;
  final bool reached;
  final SettlementAction replay;
  final SettlementAction forward;
  final List<Widget> note;

  /// 宽屏：左边乐乐＋星级，右边错题卡；两块垂直居中，错题卡高度随内容（一两条不留大片空白）。
  /// 窄屏或没有错题：沿用共用 [SettlementLayout]。
  Widget _body(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= kTemplateWideBreakpoint;
    if (!wide || learned.isEmpty) {
      return SettlementLayout(
        firstTryCorrect: firstTryCorrect,
        total: total,
        rewardText: rewardText,
        learned: learned,
        learnedTitle: learnedTitle,
        learnedCardKey: const Key('chem-settlement-learned-card'),
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              flex: 5,
              child: SettlementPanel(
                firstTryCorrect: firstTryCorrect,
                total: total,
                rewardText: rewardText,
                completed: true,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              flex: 6,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.6,
                ),
                child: LxCard(
                  key: const Key('chem-settlement-learned-card'),
                  padding: EdgeInsets.zero,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: SettlementLearnedList(
                      items: learned,
                      title: learnedTitle,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      // 有的玩法把结算页放在可滚动容器里（高度无界）：给一个有限高度，底栏仍在页底。
      final h = c.hasBoundedHeight
          ? c.maxHeight
          : MediaQuery.sizeOf(context).height;
      return SizedBox(
        height: h,
        child: Column(
          children: [
            Expanded(child: _body(context)),
            if (note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Column(mainAxisSize: MainAxisSize.min, children: note),
              ),
            LessonBottomBar(reached: reached, replay: replay, forward: forward),
          ],
        ),
      );
    },
  );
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
