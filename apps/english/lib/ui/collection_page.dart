import 'package:material_ui/material_ui.dart';

import '../domain/knowledge_points.dart';
import '../domain/skill_card.dart';
import '../domain/word_card_album.dart';
import 'badge_wall_page.dart';

/// 知识点 id → 当前最高星级（取 Progress.mastered 中 `<id>#<level>` 键的最大值，上限 3）。
Map<String, int> starsFromMastered(Iterable<String> mastered) {
  final out = <String, int>{};
  for (final key in mastered) {
    final i = key.lastIndexOf('#');
    if (i <= 0) continue;
    final level = int.tryParse(key.substring(i + 1));
    if (level == null) continue;
    final id = key.substring(0, i);
    if (level > (out[id] ?? 0)) out[id] = level.clamp(0, 3);
  }
  return out;
}

/// 我的收集（WBS 25.7）：词卡图鉴（14.2）、伙伴技能卡（14.6）与徽章墙入口（14.3）。
/// 只展示学会的知识换来的奖励，不含付费与随机内容。
class CollectionPage extends StatelessWidget {
  const CollectionPage({
    super.key,
    required this.points,
    required this.mastered,
    this.ownedBadges = const {},
    this.coins = 0,
  });

  final List<KnowledgePoint> points;
  final List<String> mastered;
  final Set<String> ownedBadges;
  final int coins;

  @override
  Widget build(BuildContext context) {
    final stars = starsFromMastered(mastered);
    final album = buildWordCardAlbum(points, stars);
    final summary = summarizeAlbum(album);
    final skillCount = [
      for (final p in points)
        grantSkillCard(
          knowledgePointId: p.id,
          stars: stars[p.id] ?? 0,
          owned: const {},
        ),
    ].where((c) => c != null).length;
    return Scaffold(
      appBar: AppBar(title: const Text('我的收集')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '词卡图鉴 ${summary.lit}/${summary.total}',
            key: const ValueKey<String>('album-summary'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in album)
                Chip(
                  key: ValueKey<String>('album-${c.knowledgePointId}'),
                  avatar: Icon(switch (c.state) {
                    AlbumCardState.locked => Icons.lock_outline,
                    AlbumCardState.lineArt => Icons.edit,
                    AlbumCardState.color => Icons.palette,
                  }),
                  label: Text(c.name),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '伙伴技能卡 $skillCount',
            key: const ValueKey<String>('skill-summary'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Text('知识点达到 2★ 获得；练习与复习可用，Boss 战不可用。'),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            key: const ValueKey<String>('badge-wall-entry'),
            icon: const Icon(Icons.military_tech),
            label: const Text('我的徽章'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BadgeWallPage(owned: ownedBadges, coins: coins),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
