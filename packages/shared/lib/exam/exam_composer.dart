/// 组卷：纯函数，同种子同卷（S-82-a）。依据 unit-exam.md 第 1、3、4 节。
library exam_composer;

import 'exam_history_store.dart';
import 'exam_question.dart';
import 'exam_scorer.dart';
import 'exam_spec.dart';

/// 错过的知识点权重倍数。
const double kMissedKpWeightFactor = 1.5;

/// 无依赖的 xorshift32，保证各平台同种子同序列。
class _Rng {
  _Rng(int seed) : _s = ((seed ^ 0x9E3779B9) & 0xFFFFFFFF) == 0 ? 1 : ((seed ^ 0x9E3779B9) & 0xFFFFFFFF);
  int _s;
  int next() {
    var x = _s;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= (x << 5) & 0xFFFFFFFF;
    _s = x & 0xFFFFFFFF;
    return _s;
  }

  void shuffle<T>(List<T> list) {
    for (var i = list.length - 1; i > 0; i--) {
      final j = next() % (i + 1);
      final t = list[i];
      list[i] = list[j];
      list[j] = t;
    }
  }
}

class ExamComposer {
  const ExamComposer();

  /// 组卷。[history] 新到旧（与 [ExamHistoryStore.records] 一致）。
  ///
  /// 规则：
  /// - 单元测试每个有题的知识点至少 1 题；期中期末每个单元至少 1 题。
  /// - 余量按「知识点权重 × 题库量」分配；期末后半册合计占 [ExamDefaults.finalLaterHalfShare]；
  ///   上一次没掌握的知识点权重 ×1.5。
  /// - 重考排除最近 [ExamDefaults.retakeExcludeRuns] 次出过的题；题池不足时才允许重复。
  /// - 整卷至少 [ExamDefaults.priorityPoolRatio] 来自考试优先池（池内题够时），并优先选没练习过的题。
  /// - 题库没有的知识点跳过（缺口由校验器报告）。
  ExamPaper compose(
    ExamSpec spec,
    ExamScope scope,
    ExamBank bank,
    List<ExamRecord> history,
    int seed,
  ) {
    final rng = _Rng(seed);
    final kps = spec.kpsIn(scope);
    final inScope = {for (final k in kps) k.kpId};
    final candidates = <String, List<ExamQuestion>>{
      for (final k in kps)
        if (bank.forKp(k.kpId).isNotEmpty) k.kpId: bank.forKp(k.kpId),
    };
    final usable = [for (final k in kps) if (candidates.containsKey(k.kpId)) k];
    if (usable.isEmpty) {
      return ExamPaper(examId: scope.examId, seed: seed, questions: const [], points: const [], priorityCount: 0);
    }

    final cfg = spec.configFor(scope);
    final missed = history.isEmpty ? <String>{} : history.first.missedKpIds().toSet();
    final excluded = <String>{
      for (final r in history.take(spec.defaults.retakeExcludeRuns)) ...r.questionIds,
    };

    final eff = _effectiveWeights(spec, scope, usable, candidates, missed);

    // 最少配额。
    final minQuota = <String, int>{};
    if (scope.kind == ExamKind.unit) {
      for (final k in usable) {
        minQuota[k.kpId] = 1;
      }
    } else {
      for (final u in spec.unitsIn(scope)) {
        ExamKp? best;
        for (final k in u.kps) {
          if (!candidates.containsKey(k.kpId) || !inScope.contains(k.kpId)) continue;
          if (best == null || eff[k.kpId]! > eff[best.kpId]!) best = k;
        }
        if (best != null) minQuota[best.kpId] = 1;
      }
    }
    final capacity = {for (final k in usable) k.kpId: candidates[k.kpId]!.length};
    final minTotal = minQuota.values.fold<int>(0, (a, b) => a + b);
    final availTotal = capacity.values.fold<int>(0, (a, b) => a + b);
    var n = cfg.questionCount;
    if (n < minTotal) n = minTotal;
    if (n > availTotal) n = availTotal;

    // 分配：先给最少配额，再逐个给「理想份额缺口」最大的知识点。
    final quota = <String, int>{for (final k in usable) k.kpId: minQuota[k.kpId] ?? 0};
    final effSum = eff.values.fold<double>(0, (a, b) => a + b);
    var assigned = minTotal;
    while (assigned < n) {
      String? pick;
      var bestGap = double.negativeInfinity;
      for (final k in usable) {
        final id = k.kpId;
        if (quota[id]! >= capacity[id]!) continue;
        final gap = n * eff[id]! / effSum - quota[id]!;
        if (gap > bestGap + 1e-12) {
          bestGap = gap;
          pick = id;
        }
      }
      if (pick == null) break;
      quota[pick] = quota[pick]! + 1;
      assigned++;
    }

    // 选题：没出过 > 优先池 > 没练过 > 随机。
    final picks = <String, List<ExamQuestion>>{};
    final rest = <String, List<ExamQuestion>>{};
    for (final k in usable) {
      final list = List<ExamQuestion>.of(candidates[k.kpId]!);
      rng.shuffle(list);
      int rank(ExamQuestion q) =>
          (excluded.contains(q.id) ? 4 : 0) + (bank.isPriority(q.id) ? 0 : 2) + (bank.practicedIds.contains(q.id) ? 1 : 0);
      final indexed = [for (var i = 0; i < list.length; i++) (i, list[i])]
        ..sort((a, b) {
          final c = rank(a.$2).compareTo(rank(b.$2));
          return c != 0 ? c : a.$1.compareTo(b.$1);
        });
      final sorted = [for (final e in indexed) e.$2];
      final q = quota[k.kpId]!;
      picks[k.kpId] = sorted.take(q).toList();
      rest[k.kpId] = sorted.skip(q).toList();
    }

    // 优先池占比修正：用别的知识点多余配额的非池题，换成未选的池内题（不破坏重考排除）。
    final need = (spec.defaults.priorityPoolRatio * n).ceil();
    int poolCount() => picks.values.fold<int>(0, (a, l) => a + l.where((q) => bank.isPriority(q.id)).length);
    for (var guard = 0; guard < n && poolCount() < need; guard++) {
      String? from;
      ExamQuestion? drop;
      for (final k in usable) {
        if (picks[k.kpId]!.length <= (minQuota[k.kpId] ?? 0)) continue;
        for (final q in picks[k.kpId]!.reversed) {
          if (!bank.isPriority(q.id)) {
            from = k.kpId;
            drop = q;
            break;
          }
        }
        if (drop != null) break;
      }
      String? to;
      ExamQuestion? add;
      for (final k in usable) {
        for (final q in rest[k.kpId]!) {
          if (bank.isPriority(q.id) && !excluded.contains(q.id)) {
            to = k.kpId;
            add = q;
            break;
          }
        }
        if (add != null) break;
      }
      if (from == null || to == null || drop == null || add == null) break;
      picks[from]!.remove(drop);
      rest[from]!.add(drop);
      rest[to]!.remove(add);
      picks[to]!.add(add);
    }

    final questions = <ExamQuestion>[for (final k in usable) ...picks[k.kpId]!];
    final pool = questions.where((q) => bank.isPriority(q.id)).length;
    return ExamPaper(
      examId: scope.examId,
      seed: seed,
      questions: questions,
      points: ExamScorer.allocatePoints(questions.length),
      priorityCount: pool,
    );
  }

  /// 知识点有效权重：期中按单元占比（单元内按知识点权重）；期末后半册合计占 finalLaterHalfShare；
  /// 上次没掌握的 ×1.5；再乘题库量（题多的知识点多分配）。
  Map<String, double> _effectiveWeights(
    ExamSpec spec,
    ExamScope scope,
    List<ExamKp> usable,
    Map<String, List<ExamQuestion>> candidates,
    Set<String> missed,
  ) {
    final usableIds = {for (final k in usable) k.kpId};
    final unitShare = <String, double>{};
    final units = spec.unitsIn(scope);
    double kpSum(ExamUnit u) =>
        u.kps.where((k) => usableIds.contains(k.kpId)).fold<double>(0, (a, k) => a + k.weight);
    if (scope.kind == ExamKind.finalExam) {
      final firstHalf = units.where((u) => spec.midtermUnitIds.contains(u.unitId) && kpSum(u) > 0).toList();
      final later = units.where((u) => !spec.midtermUnitIds.contains(u.unitId) && kpSum(u) > 0).toList();
      final laterShare = firstHalf.isEmpty ? 1.0 : (later.isEmpty ? 0.0 : spec.defaults.finalLaterHalfShare);
      final firstShare = 1 - laterShare;
      for (final u in firstHalf) {
        unitShare[u.unitId] = firstShare / firstHalf.length;
      }
      for (final u in later) {
        unitShare[u.unitId] = laterShare / later.length;
      }
    } else {
      final total = units.fold<double>(0, (a, u) => a + kpSum(u));
      for (final u in units) {
        unitShare[u.unitId] = total == 0 ? 0 : kpSum(u) / total;
      }
    }
    final out = <String, double>{};
    for (final u in units) {
      final s = kpSum(u);
      for (final k in u.kps) {
        if (!usableIds.contains(k.kpId)) continue;
        var w = (unitShare[u.unitId] ?? 0) * (s == 0 ? 0 : k.weight / s);
        if (missed.contains(k.kpId)) w *= kMissedKpWeightFactor;
        w *= candidates[k.kpId]!.length;
        out[k.kpId] = w <= 0 ? 1e-9 : w;
      }
    }
    return out;
  }
}
