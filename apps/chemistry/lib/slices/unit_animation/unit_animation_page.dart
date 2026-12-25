import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../chem_settlement.dart';
import '../report_entry.dart';
import 'unit_animation.dart';

/// 看动画整页（C-IN-81 ②）：播完点「完成」进统一结算页，而不是直接退出。
/// 讲解只用分镜台词，不另写。
class UnitAnimationPage extends StatefulWidget {
  const UnitAnimationPage({super.key, required this.spec});
  final UnitAnimationSpec spec;

  @override
  State<UnitAnimationPage> createState() => _UnitAnimationPageState();
}

class _UnitAnimationPageState extends State<UnitAnimationPage> {
  bool _finished = false;

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    return LessonScaffold(
      subject: 'chemistry',
      title: spec.title,
      report: ChemReportButton(targetId: spec.title),
      phase: 0,
      onClose: () => Navigator.of(context).maybePop(),
      body: _finished
          ? ChemSettlement(
              firstTryCorrect: 1,
              total: 1,
              learned: [
                SettlementLearnedItem(
                  title: spec.title,
                  explanation: spec.scenes.map((s) => s.caption).join(' '),
                ),
              ],
              onReplay: () => setState(() => _finished = false),
            )
          : UnitAnimation(
              spec: spec,
              onFinished: () => setState(() => _finished = true),
            ),
    );
  }
}
