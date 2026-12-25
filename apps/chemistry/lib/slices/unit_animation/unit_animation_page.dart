import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../chem_settlement.dart';
import '../report_entry.dart';
import 'unit_animation.dart';

/// 看动画页：播完（或点「完成」）后进统一结算页，而不是直接退回（C-IN-86）。
/// 看动画不计作答，按「看完 1/1」给星；「这一局学到了什么」列出各分镜台词。
class UnitAnimationPage extends StatefulWidget {
  const UnitAnimationPage({super.key, required this.spec});
  final UnitAnimationSpec spec;

  @override
  State<UnitAnimationPage> createState() => _UnitAnimationPageState();
}

class _UnitAnimationPageState extends State<UnitAnimationPage> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    return LessonScaffold(
      subject: 'chemistry',
      title: spec.title,
      report: ChemReportButton(targetId: spec.title),
      phase: 0,
      onClose: () => Navigator.of(context).maybePop(),
      body: _done
          ? ChemSettlement(
              firstTryCorrect: 1,
              total: 1,
              learned: [
                SettlementLearnedItem(
                  title: spec.title,
                  explanation: [
                    for (final s in spec.scenes)
                      if (s.caption.isNotEmpty) s.caption,
                  ].join('\n'),
                ),
              ],
            )
          : UnitAnimation(
              spec: spec,
              onFinished: () => setState(() => _done = true),
            ),
    );
  }
}
