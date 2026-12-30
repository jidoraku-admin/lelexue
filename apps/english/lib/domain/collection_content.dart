/// 收集页的内容配置与由进度推导的展示数据（WBS 25.7，接入 14.2～14.6）。
///
/// 全部由学习进度推导或来自固定配置：不付费、不随机获取（宝箱的随机在开启时注入）。
library;

import '../data/english_edition.dart';
import 'badges.dart';
import 'boss_decoration.dart';
import 'chest.dart';
import 'progress.dart';
import 'skill_card.dart';
import 'unit.dart';

/// 装饰名称（展示用）。
const Map<String, String> decorationNames = {
  'deco.u1.lantern': '门口彩灯',
  'deco.u1.flowerbed': '问候花坛',
  'deco.u1.cabin': '友谊小屋',
  'deco.chest.windmill': '彩虹风车',
  'deco.chest.streetlamp': '星星路灯',
  'deco.chest.fountain': '小喷泉',
};

/// 单元 Boss 通过后的固定奖励：由当前册 index.json 里单元的 bossDecorations 声明，
/// 没声明的单元没有奖励；换册时由 [ensureEnglishVolume] 重新填入，不会带着别的册的奖励。
List<BossReward> get bossRewards => englishBossRewards;

/// 宝箱池：只含装饰，权重即公开概率。
const List<ChestEntry> chestPool = [
  ChestEntry(decorationId: 'deco.chest.windmill', weight: 5),
  ChestEntry(decorationId: 'deco.chest.streetlamp', weight: 3),
  ChestEntry(decorationId: 'deco.chest.fountain', weight: 2),
];

/// 知识点 id → 当前最高星级（由掌握记录 `kp#level` 推导，最高 3）。
Map<String, int> knowledgePointStars(Progress progress) {
  final out = <String, int>{};
  for (final key in progress.mastered) {
    final i = key.lastIndexOf('#');
    if (i < 0) continue;
    final level = int.tryParse(key.substring(i + 1));
    if (level == null) continue;
    final kp = key.substring(0, i);
    if ((out[kp] ?? 0) < level) out[kp] = level.clamp(0, 3);
  }
  return out;
}

/// 本单元 Boss 是否已通过。
bool bossPassed(Unit unit, Progress progress) =>
    unit.levels.any((l) => l.isBoss && progress.isPassed(l.id));

/// 已拥有的技能卡（知识点 id）：达到 2★ 即获得，每个知识点一张。
Set<String> ownedSkillCards(Progress progress) {
  final owned = <String>{};
  for (final e in knowledgePointStars(progress).entries) {
    final card = grantSkillCard(
      knowledgePointId: e.key,
      stars: e.value,
      owned: owned,
    );
    if (card != null) owned.add(card.knowledgePointId);
  }
  return owned;
}

/// 已拥有的徽章：连续三天由作答日期推导；Boss 一次通过与补救逆袭由保存的挑战次数推导
/// （只对记录之后的通过生效，旧存档不补发）。
Set<String> ownedBadges(Progress progress) {
  final out = <String>{};
  final streak = streakBadge([
    for (final a in progress.attempts) a.answeredAt.toLocal(),
  ], const <String>{});
  if (streak != null) out.add(streak);
  if (progress.bossPassAttempts > 0) {
    out.addAll(
      badgesForBossPass(
        BossPassFacts(
          unit: '',
          attemptsUsed: progress.bossPassAttempts,
          weaknessCleared: progress.remedialComeback,
        ),
        const <String>{},
      ),
    );
  }
  return out;
}

/// 已拥有的装饰 id（先 Boss 固定奖励，再宝箱装饰），用于首页展示（WBS 14.4）。
List<String> ownedDecorationIds({
  required Unit unit,
  required Progress progress,
  required Set<String> chestDecorations,
}) {
  final fixed = unlocksForPassedBosses(
    rewards: bossRewards,
    passedUnits: {if (bossPassed(unit, progress)) unit.code},
  ).decorationIds;
  return [
    ...decorationNames.keys.where(
      (id) => fixed.contains(id) || chestDecorations.contains(id),
    ),
  ];
}
