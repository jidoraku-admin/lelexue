/// 伙伴技能卡（WBS 14.6，英语-108）。
///
/// 依据 docs/product/english-game-design.md §7.4、english-reward-design.md §3：
/// - 知识点达到 2★ 后获得对应技能卡，每个知识点只获得一次；
/// - 只在练习与复习中可用，Boss 战不可用；
/// - 用卡的题目与提示一样，不计入 2★、3★ 的判定；
/// - 技能卡是学习能力类奖励，不付费、不随机。
library;

import 'hint_rule.dart';

/// 使用场景。
enum SkillCardContext { practice, review, boss }

/// 一张已获得的技能卡。
class SkillCard {
  const SkillCard({required this.knowledgePointId});

  final String knowledgePointId;
}

/// 达到 2★ 时发卡：已拥有则返回 null。
SkillCard? grantSkillCard({
  required String knowledgePointId,
  required int stars,
  required Set<String> owned,
}) {
  if (stars < 2 || owned.contains(knowledgePointId)) return null;
  return SkillCard(knowledgePointId: knowledgePointId);
}

/// 该场景下能否使用技能卡：只限练习与复习，且必须已拥有该知识点的卡。
bool canUseSkillCard({
  required SkillCardContext context,
  required String knowledgePointId,
  required Set<String> owned,
}) => context != SkillCardContext.boss && owned.contains(knowledgePointId);

/// 用过技能卡的题目是否计入 [targetStar]（2 或 3）的判定。
/// 规则与提示一致：用过卡一律不计入。
bool countsTowardStarWithCard({
  required bool correct,
  required bool hintUsed,
  required bool cardUsed,
  required int targetStar,
}) =>
    !cardUsed &&
    countsTowardStar(
      correct: correct,
      hintUsed: hintUsed,
      targetStar: targetStar,
    );
