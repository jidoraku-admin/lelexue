/// 弱点关新题（WBS 13.2，英语-60）。
///
/// 依据 docs/product/english-game-design.md「弱点关」：只练失分的知识点；
/// 题目是同知识点的不同题，不重复验收卷原题，也不重复以往弱点关出过的题。
/// 纯逻辑，不读写存储。
library;

import 'unit.dart';
import 'unit_acceptance.dart';

/// 每个失分知识点默认出几道新题。
const int weaknessQuestionsPerPoint = 2;

/// 一个失分知识点的新题情况。
class WeaknessPick {
  const WeaknessPick({
    required this.knowledgePointId,
    required this.questions,
    required this.shortfall,
  });

  final String knowledgePointId;
  final List<Question> questions;

  /// 新题不足的数量（题库待补）；0 表示够用。
  final int shortfall;
}

class WeaknessRound {
  const WeaknessRound({required this.picks});

  final List<WeaknessPick> picks;

  List<Question> get questions => [for (final p in picks) ...p.questions];

  /// 有新题不足的知识点（供内容侧补题，不降级为重复原题）。
  List<String> get shortKnowledgePointIds => [
    for (final p in picks)
      if (p.shortfall > 0) p.knowledgePointId,
  ];
}

/// 生成弱点关。
///
/// - [paper]：刚失败的验收卷，其题目一律不再出现；
/// - [usedQuestionIds]：以往弱点关已出过的题；
/// - 按 [result] 失分知识点顺序、单元内题目顺序挑选；每点最多 [perPoint] 题。
/// 新题不够时如实少出并记录 shortfall，不用原题凑数。
WeaknessRound generateWeaknessRound({
  required Unit unit,
  required AcceptancePaper paper,
  required AcceptanceResult result,
  Set<String> usedQuestionIds = const {},
  int perPoint = weaknessQuestionsPerPoint,
}) {
  final exclude = <String>{
    for (final q in paper.questions) q.id,
    ...usedQuestionIds,
  };
  final picks = <WeaknessPick>[];
  for (final kp in result.failedKnowledgePointIds) {
    final chosen = <Question>[];
    for (final l in unit.levels) {
      for (final q in l.questions) {
        if (chosen.length >= perPoint) break;
        if (q.knowledgePointId == kp && !exclude.contains(q.id)) {
          chosen.add(q);
          exclude.add(q.id);
        }
      }
    }
    picks.add(
      WeaknessPick(
        knowledgePointId: kp,
        questions: chosen,
        shortfall: perPoint > chosen.length ? perPoint - chosen.length : 0,
      ),
    );
  }
  return WeaknessRound(picks: picks);
}
