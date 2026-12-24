import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../feedback_entry.dart';

/// 知识卡册里的一张卡：一课一张，学完本课才点亮（设计 §3，EN-T-244）。
class KnowledgeCard {
  const KnowledgeCard({
    required this.lessonNumber,
    required this.keyPoints,
    required this.learned,
  });

  final int lessonNumber;
  final List<String> keyPoints;
  final bool learned;
}

/// 本单元已集卡数（只作展示，不做任何门槛）。
int knowledgeCardsCollected(List<KnowledgeCard> cards) =>
    cards.where((c) => c.learned).length;

/// 集齐本单元全部要点卡（有卡才算集齐）。
bool knowledgeAlbumComplete(List<KnowledgeCard> cards) =>
    cards.isNotEmpty && knowledgeCardsCollected(cards) == cards.length;

/// 知识卡册：每课一张要点卡，没学的显示「学完本课点亮」。
class KnowledgeAlbumPage extends StatelessWidget {
  const KnowledgeAlbumPage({
    super.key,
    required this.unitTitle,
    required this.cards,
  });

  final String unitTitle;
  final List<KnowledgeCard> cards;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text('$unitTitle 知识卡册'),
        actions: [englishReportButton(gameId: 'knowledge_album')],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '已集 ${knowledgeCardsCollected(cards)}/${cards.length} 张',
            key: const Key('album-count'),
            style: t.titleMedium,
          ),
          if (knowledgeAlbumComplete(cards))
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text('本单元卡册集齐了！', key: Key('album-complete')),
            ),
          const SizedBox(height: 8),
          for (final c in cards)
            LxCard(
              key: Key('album-card-${c.lessonNumber}'),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Lesson ${c.lessonNumber}', style: t.titleMedium),
                    const SizedBox(height: 4),
                    if (c.learned)
                      for (final p in c.keyPoints) Text('• $p')
                    else
                      const Text('学完本课点亮这张卡'),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
