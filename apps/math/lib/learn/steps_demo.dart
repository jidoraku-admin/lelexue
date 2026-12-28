// 学页「动一动」真操作：分步演示，每点一次多显示一步（MA-72，第三单元千米、步长估路程）。
// shown 为已显示的步数；0 表示还没点，只给提示；超过总数按总数算。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors;

import '../layout/math_layout.dart';

int stepsDemoVisible(int total, int shown) => shown.clamp(0, total);

class StepsDemo extends StatelessWidget {
  const StepsDemo({super.key, required this.steps, required this.shown});

  final List<String> steps;
  final int shown;

  @override
  Widget build(BuildContext context) {
    final n = stepsDemoVisible(steps.length, shown);
    return Column(
      key: const Key('steps-demo'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (n == 0) const Text('点「动一动」，一步一步看。', key: Key('steps-demo-empty')),
        for (var i = 0; i < n; i++)
          // MA-200：新出现的最后一步滚进可见区，不被底栏盖住。
          _wrap(
            i == n - 1,
            Container(
              key: Key('steps-demo-step-$i'),
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: i == n - 1 ? LxColors.sun : null,
                border: Border.all(color: LxColors.text, width: 2),
              ),
              child: Text(
                '第 ${i + 1} 步：${steps[i]}',
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),
      ],
    );
  }

  static Widget _wrap(bool last, Widget w) =>
      last ? MathEnsureVisible(child: w) : w;
}
