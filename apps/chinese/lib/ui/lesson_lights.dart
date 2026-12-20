// CH-66-e：课站点「学、练、闯」三盏灯（设计见 docs/product/chinese-learn-first-design.md 第 4 节）。
// 灯只显示状态，不阻挡进入。

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors;

/// 汉字工坊挑战关完成的步骤名（进度键 `lesson<N>.workshop`）。
const String chineseWorkshopStep = 'workshop';

class LessonLights extends StatelessWidget {
  const LessonLights({
    super.key,
    required this.learned,
    required this.practiced,
    required this.challenged,
  });

  /// 学：学习关完成；练：六步任一步 ≥1★；闯：本课汉字工坊通关。
  final bool learned;
  final bool practiced;
  final bool challenged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _lamp('学', learned),
        _lamp('练', practiced),
        _lamp('闯', challenged),
      ],
    );
  }

  Widget _lamp(String label, bool on) => Padding(
    padding: const EdgeInsets.only(right: 12),
    child: Row(
      key: ValueKey('light-$label-${on ? 'on' : 'off'}'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          on ? Icons.lightbulb : Icons.lightbulb_outline,
          size: 18,
          color: on ? LxColors.sun : LxColors.starOff,
        ),
        const SizedBox(width: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: LxColors.text),
        ),
      ],
    ),
  );
}
