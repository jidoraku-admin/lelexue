// CH-100：课后题要点卡页。列出本课课后题的要求与方法，有题时底部进入练习。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxButton, LxColors;

import '../data/after_class_items.dart';

class AfterClassPage extends StatelessWidget {
  const AfterClassPage({
    super.key,
    required this.lesson,
    required this.onPractice,
    required this.onExit,
  });

  final AfterClassLesson lesson;

  /// 进入本课练习；本课没有可判断的要点时为 null。
  final VoidCallback? onPractice;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('第 ${lesson.lesson} 课 课后题要点（${lesson.page}）'),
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
          for (var i = 0; i < lesson.cards.length; i++)
            Padding(
              key: ValueKey('after-class-card-$i'),
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${i + 1}. ${lesson.cards[i].point}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: LxColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    lesson.cards[i].method,
                    style: const TextStyle(color: LxColors.text),
                  ),
                ],
              ),
            ),
          if (onPractice != null)
            LxButton.primary(
              key: const ValueKey('after-class-practice'),
              label: '开始练习',
              onPressed: onPractice,
            ),
        ],
      ),
    );
  }
}
