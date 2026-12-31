import 'package:material_ui/material_ui.dart';
import 'package:shared/progress/lesson_flow.dart';
import 'package:shared/widgets/widgets.dart';

import 'chemistry_result.dart' show ChemSettlementScaffold;

/// 课内「下一步」的来源（可选）。列表页把本课的步骤顺序和「打开某一步／下一课」交给它，
/// 结算页的主按钮就能直达下一活动；没人提供时主按钮是「完成，回到课」。
class ChemLessonFlow extends InheritedWidget {
  const ChemLessonFlow({
    super.key,
    required this.steps,
    required this.current,
    this.openStep,
    this.openNextLesson,
    required super.child,
  });

  final List<FlowStep> steps;
  final FlowStep current;
  final void Function(FlowStep step)? openStep;
  final VoidCallback? openNextLesson;

  static ChemLessonFlow? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ChemLessonFlow>();

  @override
  bool updateShouldNotify(ChemLessonFlow old) =>
      steps != old.steps ||
      current != old.current ||
      openStep != old.openStep ||
      openNextLesson != old.openNextLesson;
}

/// 化学各玩法过关后的统一结算页：共用 [SettlementLayout] + 固定底栏 [LessonBottomBar]。
/// 乐乐按成绩给表情、星级随首次正确率；没到 1★ 主按钮是「再练一组」，到了是「下一步」；
/// 右栏「这一局的错题」点开看讲解。讲解文字只用本玩法已有的讲解，不另写。
class ChemSettlement extends StatelessWidget {
  const ChemSettlement({
    super.key,
    required this.firstTryCorrect,
    required this.total,
    required this.learned,
    this.onReplay,
  });

  final int firstTryCorrect;
  final int total;
  final List<SettlementLearnedItem> learned;
  final VoidCallback? onReplay;

  @override
  Widget build(BuildContext context) {
    void back() => Navigator.of(context).maybePop();
    final flow = ChemLessonFlow.maybeOf(context);
    final next = resolveNext(
      steps: flow?.steps ?? const [],
      current: flow?.current ?? FlowStep.practice,
      openStep: flow == null
          ? null
          : (step) {
              back();
              flow.openStep?.call(step);
            },
      openNextLesson: flow?.openNextLesson == null
          ? null
          : () {
              back();
              flow!.openNextLesson!();
            },
      back: back,
    );
    final reached = settlementStars(firstTryCorrect, total) >= 1;
    return KeyedSubtree(
      key: const Key('chem-settlement'),
      child: ChemSettlementScaffold(
        firstTryCorrect: firstTryCorrect,
        total: total,
        learned: learned,
        learnedTitle: '这一局的错题',
        rewardText: reached ? null : '还要再练一组',
        reached: reached,
        replay: (
          label: reached ? '再玩一组' : '再练一组',
          key: const Key('chem-replay'),
          onTap: onReplay ?? back,
        ),
        forward: (
          label: next.label,
          key: const Key('chem-settlement-next'),
          onTap: next.go ?? back,
        ),
      ),
    );
  }
}
