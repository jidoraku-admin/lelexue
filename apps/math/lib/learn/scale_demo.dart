// 学页「动一动」真操作：往天平里放物品（第三单元 3.12 克与千克）与曹冲称象（3.13 等量代换）。
// 物品只放教材里出现的量级：克用于轻的东西，千克用于较重的东西；每点一次换下一件。
import 'package:material_ui/material_ui.dart';

class ScaleItem {
  const ScaleItem(this.name, this.amount, this.unit, this.note);
  final String name;
  final int amount;
  final String unit;
  final String note;
}

const scaleItems = [
  ScaleItem('1 枚硬币', 6, '克', '很轻，用克。'),
  ScaleItem('1 个鸡蛋', 50, '克', '较轻，用克。'),
  ScaleItem('1 袋盐', 500, '克', '500 克，是半千克。'),
  ScaleItem('2 袋盐', 1000, '克', '1000 克，就是 1 千克。'),
  ScaleItem('1 袋大米', 5, '千克', '较重，用千克。'),
];

String scaleDemoCaption(int step) {
  final it = scaleItems[step % scaleItems.length];
  return '天平里放了${it.name}，约 ${it.amount} ${it.unit}。${it.note}';
}

/// 曹冲称象三步：象上船画水位线 → 换下象 → 装石头到同一水位线。
const weighSteps = [
  '大象上船，船沉到一个位置，在船边画上水位线。',
  '把大象牵下船，船浮起来，水位线露出水面。',
  '往船里装石头，一直装到水位线再次齐水面：石头的总重量等于大象的重量。',
];

String weighDemoCaption(int step) => weighSteps[step % weighSteps.length];

class ScaleDemo extends StatelessWidget {
  const ScaleDemo({super.key, required this.step, this.weigh = false});
  final int step;

  /// true：曹冲称象；false：天平称物品。
  final bool weigh;

  @override
  Widget build(BuildContext context) {
    return Text(
      weigh ? weighDemoCaption(step) : scaleDemoCaption(step),
      key: const Key('scale-demo-caption'),
      style: const TextStyle(fontSize: 16),
    );
  }
}
