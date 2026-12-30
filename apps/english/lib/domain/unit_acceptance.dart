import 'unit.dart';

/// 单元验收卷（features §3）：验收卷从单元题库生成，覆盖单元内每个知识点，
/// 且不与该学生做过的练习题重复；分数率 ≥ 90% 通过，否则进入补救。
///
/// 通过门槛：分数率 90%（0002 与 #25 中事决定）。
const double acceptancePassRate = 0.9;

/// 每单元验收卷题量上限：不超过 20 题（#25 2026-11-26 中事决定）。
const int acceptanceMaxQuestions = 20;

/// 每天最多验收次数（features §3「防止刷分」）。
const int acceptanceDailyLimit = 2;

/// 两次验收之间的最短间隔（features §3「给学生复习的时间」）。
const Duration acceptanceMinInterval = Duration(hours: 2);

class AcceptanceException implements Exception {
  const AcceptanceException(this.message);
  final String message;

  @override
  String toString() => 'AcceptanceException: $message';
}

/// 验收卷不设时限（#25 2026-11-26 中事决定）。
class AcceptancePaper {
  const AcceptancePaper({required this.unit, required this.questions});

  final String unit;
  final List<Question> questions;

  int get total => questions.length;
}

class AcceptanceResult {
  const AcceptanceResult({
    required this.correct,
    required this.total,
    required this.failedKnowledgePointIds,
  });

  final int correct;
  final int total;

  /// 失分的知识点（去重，按出现顺序），用于安排补救练习。
  final List<String> failedKnowledgePointIds;

  /// 分数率 = 得分 ÷ 满分；题目为空时视为 0。
  double get rate => total == 0 ? 0 : correct / total;

  bool get passed => total > 0 && correct * 10 >= total * 9;
}

/// 补救题数上限：每个失分知识点最多 3 题，一次补救不超过 10 题。
const int remediationPerPoint = 3;
const int remediationMax = 10;

class UnitAcceptance {
  const UnitAcceptance();

  /// 该单元所有有知识点标注的题目涉及的知识点（去重，按出现顺序）。
  List<String> knowledgePointIds(Unit unit) {
    final seen = <String>{};
    return [
      for (final l in unit.levels)
        for (final q in l.questions)
          if (q.knowledgePointId != null && seen.add(q.knowledgePointId!))
            q.knowledgePointId!,
    ];
  }

  /// 生成验收卷。每个知识点取一道题，按以下顺序找候选（总监 2026-12-13 中事 A2）：
  /// 1. 题库 [bank]（question_bank/`unit<N>_choose.json`）中学生没做过的题；
  /// 2. 单元关卡中没做过的题；
  /// 3. 题库中做过的题；4. 单元关卡中做过的题。
  /// 关卡题都在练习路径上，学生达到 2★ 时通常都已做过，所以验收以题库为主。
  /// [rotation] 让同一候选列表在多次验收间轮换（可传已验收次数）。
  /// 某知识点一题都没有时才抛出异常；题量超过 [acceptanceMaxQuestions] 时抛出异常。
  AcceptancePaper generate({
    required Unit unit,
    required Set<String> practicedQuestionIds,
    List<Question> bank = const [],
    int rotation = 0,
  }) {
    final kps = knowledgePointIds(unit);
    if (kps.isEmpty) {
      throw AcceptanceException('${unit.code} 没有标注知识点的题目');
    }
    if (kps.length > acceptanceMaxQuestions) {
      throw AcceptanceException(
        '${unit.code} 的知识点 ${kps.length} 个，超过验收卷上限 $acceptanceMaxQuestions 题',
      );
    }
    final levelQuestions = [for (final l in unit.levels) ...l.questions];
    final picked = <Question>[];
    for (final kp in kps) {
      List<Question> from(Iterable<Question> source, {required bool done}) => [
        for (final q in source)
          if (q.knowledgePointId == kp &&
              practicedQuestionIds.contains(q.id) == done &&
              !picked.any((p) => p.id == q.id))
            q,
      ];
      final tiers = [
        from(bank, done: false),
        from(levelQuestions, done: false),
        from(bank, done: true),
        from(levelQuestions, done: true),
      ];
      final candidates = tiers.firstWhere(
        (t) => t.isNotEmpty,
        orElse: () => const [],
      );
      if (candidates.isEmpty) {
        throw AcceptanceException('${unit.code} 的知识点 $kp 没有可用题目');
      }
      picked.add(candidates[rotation.abs() % candidates.length]);
    }
    return AcceptancePaper(unit: unit.code, questions: picked);
  }

  /// 判分。[answers] 为题目 id → 学生所选选项下标；未作答视为错误。
  AcceptanceResult grade(AcceptancePaper paper, Map<String, int> answers) {
    var correct = 0;
    final failed = <String>[];
    for (final q in paper.questions) {
      if (answers[q.id] == q.answer) {
        correct++;
      } else if (q.knowledgePointId != null &&
          !failed.contains(q.knowledgePointId)) {
        failed.add(q.knowledgePointId!);
      }
    }
    return AcceptanceResult(
      correct: correct,
      total: paper.total,
      failedKnowledgePointIds: failed,
    );
  }

  /// 补救安排（features §3「补救流程」）：失分知识点对应的题目，按单元内顺序，
  /// 每题只出现一次。补救题可以是学生做过的题（补救是练习，不是验收卷）。
  List<Question> remediationQuestions(Unit unit, AcceptanceResult result) {
    final failed = result.failedKnowledgePointIds.toSet();
    final seen = <String>{};
    final perPoint = <String, int>{};
    final out = <Question>[];
    for (final l in unit.levels) {
      for (final q in l.questions) {
        final kp = q.knowledgePointId;
        if (kp == null || !failed.contains(kp)) continue;
        // 每个失分知识点最多 [remediationPerPoint] 题，一次补救最多 [remediationMax] 题：
        // 只错 2 题不该补 22 题。
        if ((perPoint[kp] ?? 0) >= remediationPerPoint) continue;
        if (out.length >= remediationMax) break;
        if (!seen.add(q.id)) continue;
        perPoint[kp] = (perPoint[kp] ?? 0) + 1;
        out.add(q);
      }
    }
    return out;
  }

  /// 现在能否开始验收：未完成补救时不可再次验收；每天最多 [acceptanceDailyLimit] 次，
  /// 且距离上一次验收至少 [acceptanceMinInterval]（features §3）。
  /// 未传 [lastAttemptAt] 时只检查当日次数。
  bool canAttempt({
    required int attemptsToday,
    bool remediationPending = false,
    DateTime? lastAttemptAt,
    DateTime? now,
  }) {
    if (remediationPending) return false;
    if (attemptsToday >= acceptanceDailyLimit) return false;
    if (lastAttemptAt == null) return true;
    final current = now ?? DateTime.now();
    return current.difference(lastAttemptAt) >= acceptanceMinInterval;
  }
}
