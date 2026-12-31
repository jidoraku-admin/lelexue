/// 验收卷蓝图与不重复抽检（WBS 12.2，英语-56）。
///
/// 依据 docs/product/english-features.md §3：验收卷按蓝图生成，题目不与该学生
/// 做过的练习重复，题量不超过 20 题；同一学生连续两份卷子不出现完全相同的组合
/// （复用 combo_dedupe）。
library;

import 'combo_dedupe.dart';
import 'unit.dart';
import 'unit_acceptance.dart';

/// 蓝图：每个知识点抽几题。未列出的知识点默认 1 题。
class AcceptanceBlueprint {
  const AcceptanceBlueprint({this.perKnowledgePoint = const {}});

  final Map<String, int> perKnowledgePoint;

  int countFor(String knowledgePointId) =>
      perKnowledgePoint[knowledgePointId] ?? 1;
}

/// 按蓝图生成验收卷。
///
/// - 每个知识点按蓝图抽题，只从 [practicedQuestionIds] 之外的题中选；
/// - 某知识点可用题不足，或总题量超过 [acceptanceMaxQuestions]，抛 [AcceptanceException]；
/// - 若结果与 [previousPaperIds] 组合完全相同，则把各知识点的候选轮转一位重选，
///   仍无法避开时（题库没有富余）保留结果，由调用方决定是否补题。
AcceptancePaper generateByBlueprint({
  required Unit unit,
  required AcceptanceBlueprint blueprint,
  required Set<String> practicedQuestionIds,
  Iterable<String>? previousPaperIds,
}) {
  const gate = UnitAcceptance();
  final kps = gate.knowledgePointIds(unit);
  if (kps.isEmpty) {
    throw AcceptanceException('${unit.code} 没有标注知识点的题目');
  }
  final pools = <String, List<Question>>{};
  var total = 0;
  for (final kp in kps) {
    final need = blueprint.countFor(kp);
    final pool = <Question>[];
    final seen = <String>{};
    for (final l in unit.levels) {
      for (final q in l.questions) {
        if (q.knowledgePointId == kp &&
            !practicedQuestionIds.contains(q.id) &&
            seen.add(q.id)) {
          pool.add(q);
        }
      }
    }
    if (need < 1 || pool.length < need) {
      throw AcceptanceException(
        '${unit.code} 的知识点 $kp 需要 $need 题，可用 ${pool.length} 题',
      );
    }
    pools[kp] = pool;
    total += need;
  }
  if (total > acceptanceMaxQuestions) {
    throw AcceptanceException(
      '${unit.code} 蓝图共 $total 题，超过验收卷上限 $acceptanceMaxQuestions 题',
    );
  }

  List<Question> pick(int shift) => [
    for (final kp in kps)
      for (var i = 0; i < blueprint.countFor(kp); i++)
        pools[kp]![(i + shift) % pools[kp]!.length],
  ];

  final maxShift = pools.values
      .map((p) => p.length)
      .reduce((a, b) => a > b ? a : b);
  var picked = pick(0);
  for (
    var s = 1;
    s < maxShift && isSameCombo(picked.map((q) => q.id), previousPaperIds);
    s++
  ) {
    picked = pick(s);
  }
  return AcceptancePaper(unit: unit.code, questions: picked);
}

/// 页面用的验收卷生成（WBS 12.2，EN-T-213）：先按蓝图从「题库 + 关卡」中抽学生没做过的题
/// （题库在前，沿用中事 A2 的优先级）；某知识点没有足够新题时，退回
/// [UnitAcceptance.generate]（允许重做旧题），保证验收不会因题不够而打不开。
AcceptancePaper generateAcceptancePaper({
  required Unit unit,
  required Set<String> practicedQuestionIds,
  List<Question> bank = const [],
  int rotation = 0,
  AcceptanceBlueprint blueprint = const AcceptanceBlueprint(),
  Iterable<String>? previousPaperIds,
}) {
  final merged = unitWithBank(unit, bank);
  // 没指定蓝图时，补到 [acceptanceTargetQuestions] 题：每个知识点至少 1 题，
  // 余下的题轮流分给还有新题的知识点。90% 通过线下，10 题可以错 1 题。
  final effective = blueprint.perKnowledgePoint.isEmpty
      ? _balancedBlueprint(merged, practicedQuestionIds)
      : blueprint;
  try {
    return generateByBlueprint(
      unit: merged,
      blueprint: effective,
      practicedQuestionIds: practicedQuestionIds,
      previousPaperIds: previousPaperIds,
    );
  } on AcceptanceException {
    return const UnitAcceptance().generate(
      unit: unit,
      practicedQuestionIds: practicedQuestionIds,
      bank: bank,
      rotation: rotation,
    );
  }
}

/// 验收卷目标题量。
const int acceptanceTargetQuestions = 10;

AcceptanceBlueprint _balancedBlueprint(Unit unit, Set<String> practiced) {
  const gate = UnitAcceptance();
  final kps = gate.knowledgePointIds(unit);
  final capacity = <String, int>{};
  for (final kp in kps) {
    final seen = <String>{};
    for (final l in unit.levels) {
      for (final q in l.questions) {
        if (q.knowledgePointId == kp && !practiced.contains(q.id)) {
          seen.add(q.id);
        }
      }
    }
    capacity[kp] = seen.length;
  }
  final counts = {for (final kp in kps) kp: 1};
  var total = kps.length;
  var grew = true;
  while (total < acceptanceTargetQuestions && grew) {
    grew = false;
    for (final kp in kps) {
      if (total >= acceptanceTargetQuestions) break;
      if ((capacity[kp] ?? 0) > counts[kp]!) {
        counts[kp] = counts[kp]! + 1;
        total++;
        grew = true;
      }
    }
  }
  return AcceptanceBlueprint(perKnowledgePoint: counts);
}

/// 验收卷与补救用的「合并单元」：把验收题库作为一个关卡放在最前面。
/// 题库题带知识点，补救清单与补救页必须用同一份合并单元才能找到这些题（EN-T-498）。
Unit unitWithBank(Unit unit, List<Question> bank) {
  if (bank.isEmpty) return unit;
  return Unit(
    code: unit.code,
    title: unit.title,
    scenario: unit.scenario,
    characters: unit.characters,
    words: unit.words,
    levels: [
      Level(
        id: '${unit.code}-bank',
        stage: Stage.review,
        title: '验收题库',
        questions: bank,
        passRate: 1,
      ),
      ...unit.levels,
    ],
    validation: unit.validation,
    knowledgePoints: unit.knowledgePoints,
  );
}
