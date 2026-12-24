import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'beaker_fix_animation.dart';
import 'guide_beaker_states.dart';
import 'heat_tube_animation.dart';
import '../report_entry.dart';

/// 第一单元「实验安全」讲解页：烧杯固定、试管加热两段动画，加向导烧杯的提醒。
/// 仅作讲解，不计分。
class U1SafetyPage extends StatelessWidget {
  const U1SafetyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'chemistry',
      title: 'U1 实验安全讲解',
      report: ChemReportButton(targetId: 'U1 实验安全讲解'),
      phase: 0,
      onClose: () => Navigator.of(context).maybePop(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          GuideBeaker(state: GuideState.hint, heat: true),
          SizedBox(height: 16),
          BeakerFixAnimation(),
          SizedBox(height: 16),
          HeatTubeAnimation(),
        ],
      ),
    );
  }
}
