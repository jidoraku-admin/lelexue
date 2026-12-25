import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/sentence_card.dart';

/// 句型讲解卡（WBS 7.2）：同步渲染预写文字，显示结构、用法与例句。
class SentenceCardView extends StatelessWidget {
  const SentenceCardView({super.key, required this.card});

  final SentenceCard card;

  @override
  Widget build(BuildContext context) {
    return LxCard(
      padding: EdgeInsets.zero,
      key: const Key('sentence-card'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              card.pattern,
              key: const Key('sc-pattern'),
              style: TextStyle(
                fontFamily: LxTheme.fontFamily,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(card.usage, key: const Key('sc-usage')),
            const SizedBox(height: 8),
            for (var i = 0; i < card.examples.length; i++)
              Text(card.examples[i], key: Key('sc-example-$i')),
          ],
        ),
      ),
    );
  }
}
