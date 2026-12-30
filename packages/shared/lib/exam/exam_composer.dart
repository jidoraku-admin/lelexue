/// 组卷（S-82-a）：纯函数，同种子同卷，不同种子换题。依据 unit-exam.md 第 1、4 节。
library exam_composer;

import 'dart:math';

import 'exam_models.dart';

/// 组卷用的历史：最近出过的题与错过的知识点。
class ExamComposeHistory {
  const ExamComposeHistory({
    this.recentQuestionIds = const {},
    this.wrongKpIds = const {},
    this.seenKpIds = const {},
  });
  final Set<String> recentQuestionIds;
  final Set<String> wrongKpIds;

  /// 以前考到过的知识点；识记、了解点抽考时优先抽没考过的（决定 0097）。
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
List<int> allocate(
  int total,
  List<double> weights, {
  bool minOne = false,
  Random? rnd,
}) {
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
      final c = (exact[b] - exact[b].floor()).compareTo(
        exact[a] - exact[a].floor(),
      );
      return c != 0 ? c : a.compareTo(b);
    });
  for (var k = 0; left > 0; k++, left--) {
    out[idx[k % n]]++;
  }
  return out;
}

List<int> _weightedOrder(List<double> w, Random rnd) {
  final keyed = [
    for (var i = 0; i < w.length; i++)
      MapEntry(i, pow(rnd.nextDouble(), 1 / w[i]).toDouble()),
  ]..sort((a, b) => b.value.compareTo(a.value));
  return [for (final e in keyed) e.key];
}

/// 每题分值：总和恒 100（最大余数法，题数 > 100 时也成立）。
List<int> splitPoints(int n) =>
    n == 0 ? [] : allocate(100, List.filled(n, 1.0));

ExamPaper composeExam({
  required ExamSpec spec,
  required ExamScope scope,
  required List<ExamQuestion> bank,
  required int seed,
  ExamComposeHistory history = const ExamComposeHistory(),

  /// 只考这些知识点（「只考没掌握的」重考）。null 表示全范围。
  Set<String>? onlyKpIds,

  /// 单元测试核心点放不下时分上、下次考：第几部分（从 0 起，超出时取最后一部分）。
  int part = 0,
}) {
  if (scope.kind == ExamKind.unit && onlyKpIds == null) {
    return _composeUnit(spec, scope, bank, seed, history, part);
  }
  final d = spec.defaults;
  final rnd = Random(seed);
  final units = spec.unitsIn(scope);
  if (units.isEmpty) throw ArgumentError('范围内没有单元：$scope');

  // 1. 题量。
  var total = d.count(scope.kind);
  final kpCountAll = units.fold<int>(0, (a, u) => a + u.points.length);
  if (onlyKpIds != null) {
    final n = units.fold<int>(
      0,
      (a, u) => a + u.points.where((p) => onlyKpIds.contains(p.kpId)).length,
    );
    if (n == 0) throw ArgumentError('onlyKpIds 不在范围内');
    total = min(total, n * 2);
  } else if (scope.kind == ExamKind.unit) {
    total = max(total, kpCountAll);
  }

  // 2. 单元配额。
  final List<ExamUnit> useUnits = onlyKpIds == null
      ? units
      : units
          .where((u) => u.points.any((p) => onlyKpIds.contains(p.kpId)))
          .toList();
  final unitWeights = _unitWeights(spec, scope, useUnits);
  final unitQuota = allocate(total, unitWeights, minOne: true, rnd: rnd);

  // 3. 单元内各知识点配额，再按配额选题。
  final byKp = _indexByKp(bank);
  final picked = <ExamQuestion>[];
  final taken = <String>{};
  final shortfalls = <String, int>{};
  for (var ui = 0; ui < useUnits.length; ui++) {
    final u = useUnits[ui];
    final pts = onlyKpIds == null
        ? u.points
        : u.points.where((p) => onlyKpIds.contains(p.kpId)).toList();
    final w = [
      for (final p in pts)
        p.weight * (history.wrongKpIds.contains(p.kpId) ? d.wrongBoost : 1.0),
    ];
    final quota = allocate(unitQuota[ui], w, minOne: true, rnd: rnd);
    final unitPicked = <ExamQuestion>[];
    var carry = 0;
    for (var pi = 0; pi < pts.length; pi++) {
      final want = quota[pi];
      final chosen = _pick(
        [
          for (final q in byKp[pts[pi].kpId] ?? const <ExamQuestion>[])
            if (!taken.contains(q.id)) q,
        ],
        want,
        rnd,
        history,
        d,
      );
      unitPicked.addAll(chosen);
      taken.addAll(chosen.map((q) => q.id));
      if (chosen.length < want) {
        shortfalls[pts[pi].kpId] = want - chosen.length;
        carry += want - chosen.length;
      }
    }
    // 缺的题让同单元其他知识点有余量的补上。
    while (carry > 0) {
      var filled = false;
      for (final p in pts) {
        if (carry == 0) break;
        final more = _pick(
          (byKp[p.kpId] ?? const <ExamQuestion>[])
              .where((q) => !taken.contains(q.id))
              .toList(),
          1,
          rnd,
          history,
          d,
        );
        if (more.isNotEmpty) {
          unitPicked.addAll(more);
          taken.addAll(more.map((q) => q.id));
          carry--;
          filled = true;
        }
      }
      if (!filled) break;
    }
    // 保持知识点顺序，便于学生按课程顺序答。
    final order = {for (var i = 0; i < pts.length; i++) pts[i].kpId: i};
    unitPicked.sort((a, b) => order[a.kpId]!.compareTo(order[b.kpId]!));
    picked.addAll(unitPicked);
  }

  final pool = picked.isEmpty
      ? 0.0
      : picked.where((q) => inExamPool(q, d.poolFraction)).length /
          picked.length;
  return ExamPaper(
    scope: scope,
    seed: seed,
    questions: picked,
    points: splitPoints(picked.length),
    shortfalls: shortfalls,
    poolShare: pool,
  );
}

List<double> _unitWeights(
  ExamSpec spec,
  ExamScope scope,
  List<ExamUnit> units,
) {
  if (scope.kind != ExamKind.final_ || units.length < 2)
    return List.filled(units.length, 1.0);
  // 期末：后半册占 finalSecondHalfShare，前半册（期中范围）占其余，半册内平分。
  final first = [for (final u in units) spec.midtermUnitIds.contains(u.unitId)];
  final nFirst = first.where((b) => b).length, nSecond = units.length - nFirst;
  if (nFirst == 0 || nSecond == 0) return List.filled(units.length, 1.0);
  final s = spec.defaults.finalSecondHalfShare;
  return [for (final f in first) f ? (1 - s) / nFirst : s / nSecond];
}

/// 先避开最近出过的题，再优先考试优先池，种子打乱。
List<ExamQuestion> _pick(
  List<ExamQuestion> cands,
  int want,
  Random rnd,
  ExamComposeHistory h,
  ExamDefaults d,
) {
  if (want <= 0 || cands.isEmpty) return [];
  final shuffled = [...cands]..shuffle(rnd);
  int tier(ExamQuestion q) =>
      (h.recentQuestionIds.contains(q.id) ? 2 : 0) +
      (inExamPool(q, d.poolFraction) ? 0 : 1);
  // sort 不稳定，给原打乱位置做次序键。
  final idx = {for (var i = 0; i < shuffled.length; i++) shuffled[i].id: i};
  shuffled.sort((a, b) {
    final c = tier(a).compareTo(tier(b));
    return c != 0 ? c : idx[a.id]!.compareTo(idx[b.id]!);
  });
  return shuffled.take(want).toList();
}

/// 知识点 → 考到该点的题（主知识点与 extraKpIds 都算）。
Map<String, List<ExamQuestion>> _indexByKp(List<ExamQuestion> bank) {
  final m = <String, List<ExamQuestion>>{};
  for (final q in bank) {
    for (final k in q.kpIds) {
      (m[k] ??= []).add(q);
    }
  }
  return m;
}

/// 核心点（A）按每次上限切成几部分：放得下为 1，放不下分上、下（再多则继续切）。
int unitPartCount(ExamUnit unit, ExamDefaults d) {
  final core = unit.points.where((p) => p.kpClass == ExamKpClass.a).length;
  return max(1, (core / d.unitCount).ceil());
}

/// 单元测试组卷（决定 0097）：核心点全覆盖＋题量上限；一题可覆盖多个点；
/// 余位优先抽没考过、错过的识记／了解点；核心点放不下则分部分。
ExamPaper _composeUnit(
  ExamSpec spec,
  ExamScope scope,
  List<ExamQuestion> bank,
  int seed,
  ExamComposeHistory h,
  int part,
) {
  final d = spec.defaults;
  final unit = spec.unit(scope.unitId!);
  if (unit == null) throw ArgumentError('范围内没有单元：$scope');
  final cap = d.unitCount;
  final parts = unitPartCount(unit, d);
  final partIdx = part.clamp(0, parts - 1);
  final rnd = Random(seed + partIdx * 7919);
  final core = [
    for (final p in unit.points)
      if (p.kpClass == ExamKpClass.a) p,
  ];
  final per = parts == 1 ? core.length : (core.length / parts).ceil();
  final partCore = core.sublist(
    min(partIdx * per, core.length),
    min((partIdx + 1) * per, core.length),
  );
  final byKp = _indexByKp(bank);
  final taken = <String>{};
  final picked = <ExamQuestion>[];
  final covered = <String>{};
  final shortfalls = <String, int>{};
  final partCoreIds = {for (final p in partCore) p.kpId};

  void add(ExamQuestion q) {
    picked.add(q);
    taken.add(q.id);
    covered.addAll(q.kpIds);
  }

  int tier(ExamQuestion q) =>
      (h.recentQuestionIds.contains(q.id) ? 2 : 0) +
      (inExamPool(q, d.poolFraction) ? 0 : 1);

  // 1. 核心点全覆盖：同档里优先一题能多盖几个还没覆盖的核心点。
  for (final p in partCore) {
    if (covered.contains(p.kpId)) continue;
    final cands = [
      for (final q in byKp[p.kpId] ?? const <ExamQuestion>[])
        if (!taken.contains(q.id)) q,
    ]..shuffle(rnd);
    if (cands.isEmpty) {
      shortfalls[p.kpId] = 1;
      continue;
    }
    int gain(ExamQuestion q) => q.kpIds
        .where((k) => partCoreIds.contains(k) && !covered.contains(k))
        .length;
    final idx = {for (var i = 0; i < cands.length; i++) cands[i].id: i};
    cands.sort((a, b) {
      final t = tier(a).compareTo(tier(b));
      if (t != 0) return t;
      final g = gain(b).compareTo(gain(a));
      return g != 0 ? g : idx[a.id]!.compareTo(idx[b.id]!);
    });
    add(cands.first);
  }

  // 2. 余位：识记、了解点抽考，错过的先，其次没考过的，其余随机轮换。
  final others = [
    for (final p in unit.points)
      if (p.kpClass != ExamKpClass.a) p,
  ]..shuffle(rnd);
  int prio(ExamKnowledgePoint p) => h.wrongKpIds.contains(p.kpId)
      ? 0
      : (h.seenKpIds.contains(p.kpId) ? 2 : 1);
  final oIdx = {for (var i = 0; i < others.length; i++) others[i].kpId: i};
  others.sort((a, b) {
    final c = prio(a).compareTo(prio(b));
    return c != 0 ? c : oIdx[a.kpId]!.compareTo(oIdx[b.kpId]!);
  });
  final tested = <ExamKnowledgePoint>[...partCore];
  for (final p in others) {
    if (picked.length >= cap) break;
    if (covered.contains(p.kpId)) {
      tested.add(p);
      continue;
    }
    final got = _pick(
      [
        for (final q in byKp[p.kpId] ?? const <ExamQuestion>[])
          if (!taken.contains(q.id)) q,
      ],
      1,
      rnd,
      h,
      d,
    );
    if (got.isNotEmpty) {
      add(got.first);
      tested.add(p);
    }
  }

  // 3. 还有空位（单元知识点少）：在已考的点里加题，错过的权重更高，直到满上限或没题可加。
  while (picked.length < cap) {
    // 只在还有题可加的点里分配，保证上限内尽量配满。
    final open = [
      for (final p in tested)
        if ((byKp[p.kpId] ?? const <ExamQuestion>[])
            .any((q) => !taken.contains(q.id)))
          p,
    ];
    if (open.isEmpty) break;
    final w = [
      for (final p in open)
        p.weight * (h.wrongKpIds.contains(p.kpId) ? d.wrongBoost : 1.0)
    ];
    final quota = allocate(cap - picked.length, w, rnd: rnd);
    var progress = false;
    for (var i = 0; i < open.length && picked.length < cap; i++) {
      final more = _pick([
        for (final q in byKp[open[i].kpId] ?? const <ExamQuestion>[])
          if (!taken.contains(q.id)) q
      ], quota[i], rnd, h, d);
      for (final q in more) {
        if (picked.length >= cap) break;
        add(q);
        progress = true;
      }
    }
    if (!progress) break;
  }

  final order = {
    for (var i = 0; i < unit.points.length; i++) unit.points[i].kpId: i,
  };
  picked.sort((a, b) => (order[a.kpId] ?? 0).compareTo(order[b.kpId] ?? 0));
  final pool = picked.isEmpty
      ? 0.0
      : picked.where((q) => inExamPool(q, d.poolFraction)).length /
          picked.length;
  return ExamPaper(
    scope: scope,
    seed: seed,
    questions: picked,
    points: splitPoints(picked.length),
    shortfalls: shortfalls,
    poolShare: pool,
    part: partIdx,
    partCount: parts,
  );
}
