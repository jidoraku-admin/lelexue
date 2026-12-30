/// 组卷（S-82-a）：纯函数，同种子同卷，不同种子换题。依据 unit-exam.md 第 1、4 节。
library exam_composer;

import 'dart:math';

import 'exam_models.dart';

/// 组卷用的历史：最近出过的题、错过的知识点、考过的知识点。
class ExamComposeHistory {
  const ExamComposeHistory({
    this.recentQuestionIds = const {},
    this.wrongKpIds = const {},
    this.seenKpIds = const {},
  });
  final Set<String> recentQuestionIds;
  final Set<String> wrongKpIds;

  /// 以前考过的知识点；识记、了解点抽考时优先抽没考过的。
  final Set<String> seenKpIds;
}

/// 稳定哈希（不依赖平台整数宽度）。
int stableHash(String s) {
  var h = 7;
  for (final c in s.codeUnits) {
    h = (h * 31 + c) % 1000003;
  }
  return h;
}

bool inExamPool(ExamQuestion q, double fraction) =>
    q.examPool ?? (stableHash(q.id) % 100 < (fraction * 100).round());

/// 把 [total] 分给各项：最大余数法。[minOne] 时每项至少 1（total<n 时按权重随机抽 total 项各 1）。
List<int> allocate(int total, List<double> weights, {bool minOne = false, Random? rnd}) {
  final n = weights.length;
  if (n == 0 || total <= 0) return List.filled(n, 0);
  final out = List<int>.filled(n, 0);
  var rest = total;
  if (minOne) {
    if (total < n) {
      final order = _weightedOrder(weights, rnd ?? Random(0));
      for (var i = 0; i < total; i++) {
        out[order[i]] = 1;
      }
      return out;
    }
    out.fillRange(0, n, 1);
    rest -= n;
  }
  final sum = weights.fold<double>(0, (a, b) => a + b);
  final exact = [for (final w in weights) rest * w / sum];
  for (var i = 0; i < n; i++) {
    out[i] += exact[i].floor();
  }
  var left = rest - exact.fold<int>(0, (a, b) => a + b.floor());
  final idx = List.generate(n, (i) => i)
    ..sort((a, b) {
      final c = (exact[b] - exact[b].floor()).compareTo(exact[a] - exact[a].floor());
      return c != 0 ? c : a.compareTo(b);
    });
  for (var k = 0; left > 0; k++, left--) {
    out[idx[k % n]]++;
  }
  return out;
}

List<int> _weightedOrder(List<double> w, Random rnd) {
  final keyed = [
    for (var i = 0; i < w.length; i++) MapEntry(i, pow(rnd.nextDouble(), 1 / w[i]).toDouble()),
  ]..sort((a, b) => b.value.compareTo(a.value));
  return [for (final e in keyed) e.key];
}

/// 每题分值：总和恒 100（最大余数法，题数 > 100 时也成立）。
List<int> splitPoints(int n) => n == 0 ? [] : allocate(100, List.filled(n, 1.0));

ExamPaper composeExam({
  required ExamSpec spec,
  required ExamScope scope,
  required List<ExamQuestion> bank,
  required int seed,
  ExamComposeHistory history = const ExamComposeHistory(),

  /// 只考这些知识点（「只考没掌握的」重考）。null 表示全范围。
  Set<String>? onlyKpIds,
}) {
  final d = spec.defaults;
  final rnd = Random(seed);
  final units = spec.unitsIn(scope);
  if (units.isEmpty) throw ArgumentError('范围内没有单元：$scope');

  // 1. 题量：单元测试固定为 unitCount（不随知识点数增加）；重考只考没掌握的时按点数缩小。
  var total = d.count(scope.kind);
  if (onlyKpIds != null) {
    final n = units.fold<int>(0, (a, u) => a + u.points.where((p) => onlyKpIds.contains(p.kpId)).length);
    if (n == 0) throw ArgumentError('onlyKpIds 不在范围内');
    total = min(total, n * 2);
  }

  // 2. 本份卷的知识点：先按重考限定，再按分份取本份。
  final scoped = <ExamUnit, List<ExamKnowledgePoint>>{};
  for (final u in units) {
    var pts = onlyKpIds == null ? u.points : u.points.where((p) => onlyKpIds.contains(p.kpId)).toList();
    if (onlyKpIds == null && scope.kind == ExamKind.unit && scope.partCount > 1) {
      pts = _partOf(pts, scope.part, scope.partCount);
    }
    if (pts.isNotEmpty) scoped[u] = pts;
  }
  final useUnits = scoped.keys.toList();
  if (useUnits.isEmpty) throw ArgumentError('范围内没有知识点：$scope');

  // 3. 单元配额，再在单元内先保证核心点、再抽识记和了解点。
  final unitWeights = _unitWeights(spec, scope, useUnits);
  final unitQuota = allocate(total, unitWeights, minOne: true, rnd: rnd);
  final byKp = <String, List<ExamQuestion>>{};
  for (final q in bank) {
    (byKp[q.kpId] ??= []).add(q);
  }
  final picked = <ExamQuestion>[];
  final shortfalls = <String, int>{};
  for (var ui = 0; ui < useUnits.length; ui++) {
    final u = useUnits[ui];
    final pts = scoped[u]!;
    final plan = _planUnit(pts, unitQuota[ui], history, d, rnd);
    final unitPicked = <ExamQuestion>[];
    final covered = <String>{};
    var carry = 0;
    for (final e in plan) {
      var want = e.value;
      // 前面的多点题已经考到了这个点，一次就够，省下的名额挪给别的点。
      if (want > 0 && covered.contains(e.key.kpId)) {
        want -= 1;
        carry += 1;
      }
      if (want <= 0) continue;
      final used = unitPicked.map((q) => q.id).toSet();
      final cands = [for (final q in byKp[e.key.kpId] ?? const <ExamQuestion>[]) if (!used.contains(q.id)) q];
      final chosen = _pick(cands, want, rnd, history, d, covered: covered);
      for (final q in chosen) {
        covered.addAll(q.kpIds);
      }
      unitPicked.addAll(chosen);
      if (chosen.length < want) {
        shortfalls[e.key.kpId] = want - chosen.length;
        carry += want - chosen.length;
      }
    }
    // 缺的题让同单元其他知识点有余量的补上（核心点优先）。
    final order = [...pts]..sort((a, b) => a.kpClass.index.compareTo(b.kpClass.index));
    while (carry > 0) {
      var filled = false;
      for (final p in order) {
        if (carry == 0) break;
        final used = unitPicked.map((q) => q.id).toSet();
        final more = _pick((byKp[p.kpId] ?? const []).where((q) => !used.contains(q.id)).toList(), 1, rnd, history, d);
        if (more.isNotEmpty) {
          unitPicked.addAll(more);
          covered.addAll(more.first.kpIds);
          carry--;
          filled = true;
        }
      }
      if (!filled) break;
    }
    // 保持知识点顺序，便于学生按课程顺序答。
    final idx = {for (var i = 0; i < pts.length; i++) pts[i].kpId: i};
    unitPicked.sort((a, b) => (idx[a.kpId] ?? 1 << 20).compareTo(idx[b.kpId] ?? 1 << 20));
    picked.addAll(unitPicked);
  }

  final testedKps = {for (final q in picked) ...q.kpIds};
  final untested = [
    for (final u in useUnits)
      for (final p in scoped[u]!)
        if (!testedKps.contains(p.kpId)) p.kpId,
  ];
  final pool = picked.isEmpty ? 0.0 : picked.where((q) => inExamPool(q, d.poolFraction)).length / picked.length;
  return ExamPaper(
    scope: scope, seed: seed, questions: picked, points: splitPoints(picked.length),
    shortfalls: shortfalls, poolShare: pool, untestedKpIds: untested,
  );
}

/// 单元内按分份取本份：核心点按顺序均分，识记、了解点也按顺序均分。
List<ExamKnowledgePoint> _partOf(List<ExamKnowledgePoint> pts, int part, int partCount) {
  List<ExamKnowledgePoint> slice(List<ExamKnowledgePoint> xs) {
    final per = (xs.length / partCount).ceil();
    final from = (part - 1) * per;
    return from >= xs.length ? [] : xs.sublist(from, min(xs.length, from + per));
  }

  final core = slice([for (final p in pts) if (p.kpClass == ExamKpClass.core) p]);
  final rest = slice([for (final p in pts) if (p.kpClass != ExamKpClass.core) p]);
  final keep = {for (final p in [...core, ...rest]) p.kpId};
  return [for (final p in pts) if (keep.contains(p.kpId)) p];
}

/// 单元内的出题计划：[(知识点, 题数)]。核心点先保证（名额不够时按「错过、没考过」优先），
/// 有余额时一半给识记、了解点抽考（优先错过和没考过的），其余给核心点加第二题。
List<MapEntry<ExamKnowledgePoint, int>> _planUnit(
  List<ExamKnowledgePoint> pts,
  int quota,
  ExamComposeHistory h,
  ExamDefaults d,
  Random rnd,
) {
  final cores = [for (final p in pts) if (p.kpClass == ExamKpClass.core) p];
  final others = [for (final p in pts) if (p.kpClass != ExamKpClass.core) p];
  final count = <String, int>{};
  int prio(ExamKnowledgePoint p) => h.wrongKpIds.contains(p.kpId) ? 0 : (h.seenKpIds.contains(p.kpId) ? 2 : 1);
  List<ExamKnowledgePoint> byPriority(List<ExamKnowledgePoint> xs) {
    final jitter = {for (final p in xs) p.kpId: rnd.nextDouble()};
    return [...xs]..sort((a, b) {
        final c = prio(a).compareTo(prio(b));
        return c != 0 ? c : jitter[a.kpId]!.compareTo(jitter[b.kpId]!);
      });
  }

  var left = quota;
  // 1) 核心点各一题；名额不够时，错过、没考过的先考。
  for (final p in byPriority(cores)) {
    if (left == 0) break;
    count[p.kpId] = 1;
    left--;
  }
  // 2) 余额：一半给识记、了解点各一题（抽考），其余给核心点加题。
  if (left > 0 && others.isNotEmpty) {
    var forOthers = min(others.length, (left / 2).ceil());
    for (final p in byPriority(others)) {
      if (forOthers == 0 || left == 0) break;
      count[p.kpId] = 1;
      forOthers--;
      left--;
    }
  }
  if (left > 0 && cores.isNotEmpty) {
    final w = [for (final p in cores) p.weight * (h.wrongKpIds.contains(p.kpId) ? d.wrongBoost : 1.0)];
    final extra = allocate(left, w, rnd: rnd);
    for (var i = 0; i < cores.length; i++) {
      count[cores[i].kpId] = (count[cores[i].kpId] ?? 0) + extra[i];
    }
    left = 0;
  }
  if (left > 0) {
    // 没有核心点：余额继续给其他点。
    final rest = byPriority(others);
    for (var i = 0; left > 0 && rest.isNotEmpty; i++, left--) {
      final p = rest[i % rest.length];
      count[p.kpId] = (count[p.kpId] ?? 0) + 1;
    }
  }
  return [for (final p in pts) if ((count[p.kpId] ?? 0) > 0) MapEntry(p, count[p.kpId]!)];
}

List<double> _unitWeights(ExamSpec spec, ExamScope scope, List<ExamUnit> units) {
  if (scope.kind != ExamKind.final_ || units.length < 2) return List.filled(units.length, 1.0);
  // 期末：后半册占 finalSecondHalfShare，前半册（期中范围）占其余，半册内平分。
  final first = [for (final u in units) spec.midtermUnitIds.contains(u.unitId)];
  final nFirst = first.where((b) => b).length, nSecond = units.length - nFirst;
  if (nFirst == 0 || nSecond == 0) return List.filled(units.length, 1.0);
  final s = spec.defaults.finalSecondHalfShare;
  return [for (final f in first) f ? (1 - s) / nFirst : s / nSecond];
}

/// 先避开最近出过的题，再优先考试优先池，种子打乱。
List<ExamQuestion> _pick(List<ExamQuestion> cands, int want, Random rnd, ExamComposeHistory h, ExamDefaults d,
    {Set<String> covered = const {}}) {
  if (want <= 0 || cands.isEmpty) return [];
  final shuffled = [...cands]..shuffle(rnd);
  // 同时考到还没考到的相关知识点的多点题优先（一题顶两题）。
  int tier(ExamQuestion q) =>
      ((h.recentQuestionIds.contains(q.id) ? 2 : 0) + (inExamPool(q, d.poolFraction) ? 0 : 1)) * 2 +
      (q.extraKpIds.any((k) => !covered.contains(k)) ? 0 : 1);
  // sort 不稳定，给原打乱位置做次序键。
  final idx = {for (var i = 0; i < shuffled.length; i++) shuffled[i].id: i};
  shuffled.sort((a, b) {
    final c = tier(a).compareTo(tier(b));
    return c != 0 ? c : idx[a.id]!.compareTo(idx[b.id]!);
  });
  return shuffled.take(want).toList();
}
