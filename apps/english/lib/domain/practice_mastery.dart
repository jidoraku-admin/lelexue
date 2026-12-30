import 'item_result.dart';
import 'kp_codes.dart';
import 'progress.dart';

/// 练一练结算里一个知识点的小结（EN-T-802）：只正向肯定，不惩罚。
class PointSummary {
  const PointSummary({
    required this.code,
    required this.name,
    required this.firstTry,
    required this.total,
  });
  final String code;
  final String name;
  final int firstTry;
  final int total;

  /// 首答正确率 ≥80% 记作「本课学会」，否则「还要再练」。
  bool get learned => total > 0 && firstTry / total >= 0.8;
}

/// 单元编码（如 unit3）→ 知识点编码里的单元段（u03）。
String? kpUnitOf(String unitCode) {
  final m = RegExp(r'(\d+)').firstMatch(unitCode);
  if (m == null) return null;
  return 'u${m.group(1)!.padLeft(2, '0')}';
}

/// 把一局的每项首答按知识点归并；查不到知识点的词句忽略。
List<PointSummary> summarizePoints(
  Iterable<ItemResult> items,
  KpCodes codes, {
  String? unit,
}) {
  final byCode = <String, (int, int)>{};
  for (final it in items) {
    final c = codes.codeOf(it.text, unit: unit);
    if (c == null) continue;
    final (f, t) = byCode[c] ?? (0, 0);
    byCode[c] = (f + (it.firstTry ? 1 : 0), t + 1);
  }
  return [
    for (final e in byCode.entries)
      PointSummary(
        code: e.key,
        name: codes.nameOf(e.key),
        firstTry: e.value.$1,
        total: e.value.$2,
      ),
  ];
}

extension PracticeMastery on Progress {
  /// 练一练一局结束：每项首答按知识点记入 attempts（题型 use，首答未用提示），
  /// 再走 [applyMastery] 同一规则；首次 2★ 时同时登记 1/3/7/15 天复习。
  /// 返回本局各知识点小结。
  List<PointSummary> recordPractice(
    String levelId,
    Iterable<ItemResult> items,
    KpCodes codes,
    DateTime now, {
    String? unit,
  }) {
    for (final it in items) {
      final c = codes.codeOf(it.text, unit: unit);
      if (c == null) continue;
      attempts.add(
        QuestionAttempt(
          questionId: 'practice:$c:${it.text}',
          knowledgePointId: c,
          levelId: levelId,
          correct: it.firstTry,
          answeredAt: now,
          itemType: 'use',
        ),
      );
    }
    applyMastery(now);
    return summarizePoints(items, codes, unit: unit);
  }
}
