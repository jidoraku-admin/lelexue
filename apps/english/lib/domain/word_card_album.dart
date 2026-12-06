/// 词卡图鉴（WBS 14.2，EN-T-074，英语-102）。
///
/// 依据 docs/product/english-game-design.md §8.4、english-reward-design.md：
/// 1★ 点亮线条画，3★ 点亮完整彩色卡；2★ 保持线条画（不提前彩色）。
/// 收集的是学会的知识，不设随机获取，也不付费。
/// 星级来自 star_rating.dart 的判定结果，本文件只做纯展示状态计算，不读存储。
/// 注：reward-design 第 49 行写「2★ 词卡彩色化」，与 §8.4 及 WBS「3★ 彩色」不一致，
/// 本实现按 WBS 与 §8.4；待总监在设计定稿中统一。
library;

import 'knowledge_points.dart';

/// 图鉴卡的显示状态。
enum AlbumCardState { locked, lineArt, color }

/// 星级 → 图鉴卡状态。
AlbumCardState albumStateForStars(int stars) {
  if (stars >= 3) return AlbumCardState.color;
  if (stars >= 1) return AlbumCardState.lineArt;
  return AlbumCardState.locked;
}

class AlbumCard {
  const AlbumCard({
    required this.knowledgePointId,
    required this.name,
    required this.stars,
    required this.state,
  });

  final String knowledgePointId;
  final String name;
  final int stars;
  final AlbumCardState state;
}

class AlbumSummary {
  const AlbumSummary({
    required this.total,
    required this.lineArt,
    required this.color,
  });

  final int total;
  final int lineArt;
  final int color;

  /// 已点亮（线条或彩色）的数量。
  int get lit => lineArt + color;
}

/// 按单元知识点顺序生成图鉴；[stars] 为知识点 id → 当前星级，缺省视为 0。
List<AlbumCard> buildWordCardAlbum(
  List<KnowledgePoint> points,
  Map<String, int> stars,
) => [
  for (final p in points)
    AlbumCard(
      knowledgePointId: p.id,
      name: p.name,
      stars: (stars[p.id] ?? 0).clamp(0, 3),
      state: albumStateForStars(stars[p.id] ?? 0),
    ),
];

AlbumSummary summarizeAlbum(List<AlbumCard> cards) => AlbumSummary(
  total: cards.length,
  lineArt: cards.where((c) => c.state == AlbumCardState.lineArt).length,
  color: cards.where((c) => c.state == AlbumCardState.color).length,
);
