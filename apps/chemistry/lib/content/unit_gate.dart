import '../scoring/chemistry_scoring.dart';
import 'question.dart';
import 'unit1_question_loader.dart';

/// 单元与星级开放规则（全面自评 2026-12-13）。
///
/// - 单元按顺序开放（docs/product/chemistry.md「单元按教材顺序解锁」）：
///   数据里的首个单元始终开放（不假设编号从 1 开始）；第 N 单元的 1★ 题组里出现的知识点全部达到 1★，才开放第 N+1 单元。
/// - 单元内 1★ → 2★ → 3★ 依序开放（docs/product/chemistry-unit1-acceptance.md 第 1 条）：
///   L★ 题组里的知识点，如果本单元有它的 (L−1)★ 题，就要先达到 (L−1)★。
///   本单元没有它的低一级题时不设门槛，避免永远打不开。
/// 测试环境全部解锁（S-45-z 真人反馈 2026-12-14：测试阶段先不上锁）。
/// 构建时传 `--dart-define=LELEXUE_UNLOCK_ALL=true` 打开；正式版不传，仍按上面的规则开放。
const chemistryUnlockAll = bool.fromEnvironment('LELEXUE_UNLOCK_ALL');

class ChemistryUnitGate {
  const ChemistryUnitGate(
    this.units,
    this.scoring, {
    this.unlockAll = chemistryUnlockAll,
  });

  /// 全部单元与星级题组直接开放（测试环境）。
  final bool unlockAll;

  /// 单元号 → 本单元题目。
  final Map<int, UnitQuestionSet> units;
  final ChemistryScoring scoring;

  static Iterable<Question> _all(UnitQuestionSet q) =>
      q.sets.values.expand((l) => l);

  /// 第 [unit] 单元需要达到 1★ 的知识点。
  Set<String> oneStarPoints(int unit) {
    final q = units[unit];
    if (q == null) return const {};
    return {
      for (final x in _all(q))
        if (x.level == 1) x.knowledgePointId,
    };
  }

  /// 第 [unit] 单元已达到 1★ 的知识点个数。
  int oneStarDone(int unit) =>
      oneStarPoints(unit).where((k) => scoring.isMastered(k, 1)).length;

  bool unitCleared(int unit) =>
      oneStarPoints(unit).every((k) => scoring.isMastered(k, 1));

  bool unitUnlocked(int unit) {
    if (unlockAll) return true;
    // 首单元由数据决定（H-12）：数据里编号比它小的单元都通关才开放；没有更小的单元即始终开放。
    for (final u in units.keys) {
      if (u < unit && !unitCleared(u)) return false;
    }
    return true;
  }

  /// 第 [unit] 单元里，[questions]（同一题组）开放前还没达到前一级的知识点。为空表示已开放。
  List<String> blockers(int unit, List<Question> questions) {
    final q = units[unit];
    if (unlockAll || q == null || questions.isEmpty) return const [];
    final out = <String>{};
    for (final x in questions) {
      final need = x.level - 1;
      if (need < 1) continue;
      final hasLower = _all(
        q,
      ).any((y) => y.knowledgePointId == x.knowledgePointId && y.level == need);
      if (hasLower && !scoring.isMastered(x.knowledgePointId, need)) {
        out.add(x.knowledgePointId);
      }
    }
    return out.toList();
  }

  /// 题组的星级（取题目最高等级）。
  static int levelOf(List<Question> questions) =>
      questions.fold(1, (m, x) => x.level > m ? x.level : m);
}
