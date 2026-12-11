// 数学掌握度规则声明（学科自定，#3 F5）。
//
// 依据：#3 项目总监 2026-11-26 批次审核——1★ 门槛与英语、物理一致：
// 正确率 ≥80% 且不少于 5 次作答。发布由数据平台按本声明执行（#92），
// 数学只生成草稿，不生成 eventId，也不直接发布 MasteryChanged。
// 经验发放（grantsExperience）按总监定稿（#191，2026-11-29）：1★ 首次达到时给经验。

class MasteryRuleDecl {
  const MasteryRuleDecl({
    required this.level,
    required this.minAccuracy,
    required this.minAttempts,
    required this.grantsExperience,
  });

  final int level;
  final double minAccuracy;
  final int minAttempts;
  final bool grantsExperience;

  bool isMetBy({required int attempts, required int correct}) =>
      attempts >= minAttempts &&
      attempts > 0 &&
      correct / attempts >= minAccuracy;
}

/// 数学 1★ 规则。
const MasteryRuleDecl mathLevel1Rule = MasteryRuleDecl(
  level: 1,
  minAccuracy: 0.8,
  minAttempts: 5,
  grantsExperience: true,
);

/// 数学 3★ 声明（MA-18 第三节，MA-34 接入；D-06e 已在 mastery-rules/math.json 追加）：
/// 知识点达 2★ 后间隔 ≥3 个 UTC 自然日，复习题答对一次即通过（spaced_review_pass）。
/// 调度与判定由数据平台承担，数学只提供题目选择与展示；间隔天数为规则文件字段，可调。
class SpacedReviewRuleDecl {
  const SpacedReviewRuleDecl({
    required this.level,
    required this.minPasses,
    required this.reviewGapDays,
    required this.grantsExperience,
  });

  final int level;
  final int minPasses;
  final int reviewGapDays;
  final bool grantsExperience;
}

const SpacedReviewRuleDecl mathLevel3Rule = SpacedReviewRuleDecl(
  level: 3,
  minPasses: 1,
  reviewGapDays: 3,
  grantsExperience: true,
);

/// 数学声明的全部正确率规则（1★、2★；3★ 为间隔复习，见 [mathLevel3Rule]，由数据平台调度）。
const List<MasteryRuleDecl> mathMasteryRules = [mathLevel1Rule, mathLevel2Rule];

/// 数学 2★ 声明（MA-18 定稿，MA-34 接入）：只统计 math.apply_choice 的作答，
/// 正确率 ≥80% 且不少于 5 题，window=all；与 mastery-rules/math.json 一致（D-06e）。
/// 经验按 MA-18 第二节第 6 条：2★ 为 1★ 的 1.5 倍（见 xp/xp_ledger.dart）。
const String mathLevel2ItemType = 'math.apply_choice';
const MasteryRuleDecl mathLevel2Rule = MasteryRuleDecl(
  level: 2,
  minAccuracy: 0.8,
  minAttempts: 5,
  grantsExperience: true,
);
