import 'package:material_ui/material_ui.dart';

import 'beaker_fix_animation.dart';
import 'guide_beaker_states.dart';
import 'heat_tube_animation.dart';

/// 第一单元「实验安全」讲解页：烧杯固定、试管加热两段动画，加向导烧杯的提醒。
/// 仅作讲解，不计分。
class U1SafetyPage extends StatelessWidget {
  const U1SafetyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('U1 实验安全讲解')),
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
