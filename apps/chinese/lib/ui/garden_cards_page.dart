// CH-106：语文园地学页。按栏列任务与方法，日积月累只显示篇名与条数，第 4 单元附快乐读书吧打卡清单。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxButton, LxColors;

import '../data/garden_cards.dart';

class GardenCardsPage extends StatelessWidget {
  const GardenCardsPage({
    super.key,
    required this.garden,
    required this.onPractice,
    required this.onExit,
  });

  final GardenUnit garden;

  /// 进入本单元园地练习；没有题时为 null。
  final VoidCallback? onPractice;
  final VoidCallback onExit;

  String _riji() {
    final kind = garden.rijiKind ?? '句子';
    if (garden.rijiTitle == null) {
      return '日积月累：本单元有 ${garden.rijiCount} 条$kind，读一读、记一记，在合适的时候用上。';
    }
    return '日积月累：$kind《${garden.rijiTitle}》，读准、读通，再试着背一背。';
  }

  @override
  Widget build(BuildContext context) {
    const bold = TextStyle(fontWeight: FontWeight.bold, color: LxColors.text);
    const body = TextStyle(color: LxColors.text);
    return Scaffold(
      appBar: AppBar(
        title: Text('${garden.garden}（${garden.page}）'),
        leading: IconButton(
          key: const ValueKey('exit-button'),
          tooltip: '退出',
          icon: const Icon(Icons.arrow_back),
          onPressed: onExit,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (var i = 0; i < garden.cards.length; i++)
            Padding(
              key: ValueKey('garden-card-$i'),
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${garden.cards[i].column}：${garden.cards[i].task}',
                    style: bold,
                  ),
                  const SizedBox(height: 4),
                  Text(garden.cards[i].method, style: body),
                ],
              ),
            ),
          if (garden.rijiCount > 0)
            Padding(
              key: const ValueKey('garden-riji'),
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_riji(), style: body),
            ),
          if (garden.readingBarTitle != null)
            Padding(
              key: const ValueKey('garden-reading-bar'),
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('快乐读书吧：${garden.readingBarTitle}', style: bold),
                  for (final b in garden.readingBarBooks) ...[
                    const SizedBox(height: 4),
                    Text('《${b.$1}》：${b.$2.join('；')}', style: body),
                  ],
                ],
              ),
            ),
          if (onPractice != null)
            LxButton.primary(
              key: const ValueKey('garden-practice'),
              label: '开始练习',
              onPressed: onPractice,
            ),
        ],
      ),
    );
  }
}
