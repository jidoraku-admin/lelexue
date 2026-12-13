/// 星级判定与事件发布（WBS 10.4，英语-51/86）。
///
/// 依据 docs/product/english-features.md §2 掌握度规则：
/// - 1★ 认识：识别类题（听辨、选词）正确率 ≥ 80%，且至少 5 题；
/// - 2★ 会用：应用类题（补全、句型转换）正确率 ≥ 80%，且至少 5 题；
/// - 3★ 迁移：新语境题正确率 ≥ 80%，且间隔复习通过一次。
/// 提示规则（10.2，english-game-design §9.2）：用过提示的题不计入 2★、3★ 的判定，
/// 1★ 仍可计入（提示题最多计 1★）。
/// 本文件只做纯判定，不依赖存储。发布范围由 [publishableStarLevels] 决定：
/// 共通目前只有 2★ 的掌握规则（见 mastery_rules.dart），1★、3★ 先判定、不发布。
library;

import 'mastery.dart';
import 'progress.dart';

/// 题目所属的判定类别。
enum StarCategory { recognize, apply, transfer }

const double starPassRate = 0.8;
const int starMinCount = 5;

/// 当前允许发布 MasteryChanged 的星级（与 englishMasteryRules 一致）。
const Set<int> publishableStarLevels = {2};

/// 一次作答的星级判定输入。
class StarAttempt {
  const StarAttempt({
    required this.knowledgePointId,
    required this.category,
    required this.correct,
    this.hintUsed = false,
  });

  final String knowledgePointId;
  final StarCategory category;
  final bool correct;
  final bool hintUsed;
}

/// 某知识点当前达到的星级（0 表示尚未达到 1★）。星级逐级：未达 2★ 则不会有 3★。
int starLevelFor(
  String knowledgePointId,
  List<StarAttempt> attempts, {
  required bool spacedReviewPassed,
}) {
  bool meets(StarCategory c, {required bool countHinted}) {
    final list = attempts
        .where(
          (a) =>
              a.knowledgePointId == knowledgePointId &&
              a.category == c &&
              (countHinted || !a.hintUsed),
        )
        .toList();
    if (list.length < starMinCount) return false;
    final correct = list.where((a) => a.correct).length;
    return correct / list.length >= starPassRate;
  }

  if (!meets(StarCategory.recognize, countHinted: true)) return 0;
  if (!meets(StarCategory.apply, countHinted: false)) return 1;
  if (!(meets(StarCategory.transfer, countHinted: false) &&
      spacedReviewPassed)) {
    return 2;
  }
  return 3;
}

/// 找出本次新达到、且允许发布的星级结果（跳过 [alreadyMastered] 中已有的；
/// 一次跨多级时，每一级各出一条）。
List<MasteryAchievement> evaluateStars({
  required List<StarAttempt> attempts,
  required Set<String> alreadyMastered,
  required Set<String> spacedReviewPassedKps,
  required DateTime now,
  Set<int> publishLevels = publishableStarLevels,
}) {
  final kps = {for (final a in attempts) a.knowledgePointId}.toList()..sort();
  final result = <MasteryAchievement>[];
  for (final kp in kps) {
    final level = starLevelFor(
      kp,
      attempts,
      spacedReviewPassed: spacedReviewPassedKps.contains(kp),
    );
    for (var l = 1; l <= level; l++) {
      if (!publishLevels.contains(l)) continue;
      final a = MasteryAchievement(
        knowledgePointId: kp,
        level: l,
        achievedAt: now.toUtc(),
      );
      if (alreadyMastered.contains(a.key)) continue;
      result.add(a);
    }
  }
  return result;
}

/// 2★ 发布门：该知识点的应用题剔除提示题后，仍满足最少题数与正确率。
bool appliedWithoutHint(String knowledgePointId, List<QuestionAttempt> all) {
  final list = all
      .where(
        (a) =>
            a.knowledgePointId == knowledgePointId &&
            a.itemType == 'use' &&
            !a.hintUsed,
      )
      .toList();
  if (list.length < starMinCount) return false;
  return list.where((a) => a.correct).length / list.length >= starPassRate;
}
