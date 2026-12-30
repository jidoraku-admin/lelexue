// 第 2 岛「混合运算」入口页（#3，#241 定稿：只开放入口与向导介绍，不做关卡）。
// 未开放时显示锁定状态与「升到 N 级开放」，不进入任何关卡。
import 'package:material_ui/material_ui.dart';

import '../layout/math_layout.dart';
import '../units/unit_manifest.dart';
import 'island_unlock.dart';

class IslandEntryPage extends StatelessWidget {
  const IslandEntryPage({
    super.key,
    required this.island,
    required this.level,
    this.table = const IslandUnlockTable(),
  });

  final Island island;
  final int level;
  final IslandUnlockTable table;

  @override
  Widget build(BuildContext context) {
    final unlocked = table.isUnlocked(island.number, level);
    final needed = table.levelFor(island.number);
    return Scaffold(
      appBar: AppBar(
        leading: const MathBackButton(),
        title: Text('${mathUnitLabel(island.number)} ${island.name}'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              unlocked ? '欢迎来到「${island.name}」。' : '「${island.name}」还没有开放。',
              key: const Key('island-status'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text(
              unlocked ? '这个单元的关卡即将上线，敬请期待。' : '升到 $needed 级开放。当前等级 $level。',
              key: const Key('island-hint'),
            ),
          ],
        ),
      ),
    );
  }
}
