// 第 2 岛入口页（Q2 推荐：只开放入口页与向导介绍，不含关卡）。
// 向导角色与文案未定稿，此处为占位，待总监定稿后替换。
import 'package:material_ui/material_ui.dart';

import 'island_unlock.dart';

class IslandIntroPage extends StatelessWidget {
  const IslandIntroPage({super.key, required this.island});

  final Island island;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('第 ${island.unit} 单元 ${island.name}')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '向导介绍（文案待定稿，占位）',
              key: Key('island-${island.id}-guide'),
            ),
            const SizedBox(height: 12),
            const Text('本单元关卡待开发。'),
          ],
        ),
      ),
    );
  }
}
