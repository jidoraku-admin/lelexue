// u03.l1 第 5、7 屏：分子分成原子、原子重新组合（课本 P68，书页 61：氢气在氯气中燃烧）。
// 复用课页示意图屏里的 H₂ + Cl₂ → 分成原子 → 2HCl 三格图（原子个数前后相等有测试把关）。
import 'package:material_ui/material_ui.dart';

import '../../lesson_stage.dart';

class StageDiagramFigure extends StatelessWidget {
  const StageDiagramFigure({super.key, required this.lessonId});
  final String lessonId;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    key: const Key('fig-reaction-diagram'),
    constraints: const BoxConstraints(maxHeight: 340),
    child: ChemLessonStage(lessonId: lessonId, mode: StageMode.diagram),
  );
}
