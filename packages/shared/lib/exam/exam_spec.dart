/// 考试规格：ExamSpec 模型与 parse/validate（S-82-a）。
///
/// 依据 docs/architecture/shared/unit-exam.md 第 5 节、决定 0096。
/// 只管数据形状与校验；不写死任何课本内容，换册只换 JSON。
library exam_spec;

/// 考试种类。
enum ExamKind { unit, midterm, finalExam }

/// 一场考试的范围。[examId] 即存储键的 scope 片段：单元 id／`midterm`／`final`。
class ExamScope {
  const ExamScope.unit(String this.unitId, {this.onlyKpIds}) : kind = ExamKind.unit;
  const ExamScope.midterm({this.onlyKpIds})
      : kind = ExamKind.midterm,
        unitId = null;
  const ExamScope.finalExam({this.onlyKpIds})
      : kind = ExamKind.finalExam,
        unitId = null;

  final ExamKind kind;
  final String? unitId;

  /// 「只考没掌握的」重考时限定的知识点；null 表示全部。
  final Set<String>? onlyKpIds;

  String get examId => switch (kind) {
        ExamKind.unit => unitId!,
        ExamKind.midterm => 'midterm',
        ExamKind.finalExam => 'final',
      };
}

/// 一个知识点。
class ExamKp {
  const ExamKp({required this.kpId, required this.name, required this.lessonId, this.weight = 1});
  final String kpId;
  final String name;
  final String lessonId;
  final double weight;
}

/// 一个单元。
class ExamUnit {
  const ExamUnit({required this.unitId, required this.kps});
  final String unitId;
  final List<ExamKp> kps;
}

/// 单种考试的题量与建议用时（只作提示，不倒计时）。
class ExamKindConfig {
  const ExamKindConfig({required this.questionCount, required this.suggestedMinutes});
  final int questionCount;
  final int suggestedMinutes;
}

/// 全局默认，可被 [ExamSpec.overrides] 覆盖。
class ExamDefaults {
  const ExamDefaults({
    this.unit = const ExamKindConfig(questionCount: 20, suggestedMinutes: 25),
    this.midterm = const ExamKindConfig(questionCount: 30, suggestedMinutes: 40),
    this.finalExam = const ExamKindConfig(questionCount: 40, suggestedMinutes: 60),
    this.priorityPoolRatio = 0.5,
    this.retakeExcludeRuns = 3,
    this.finalLaterHalfShare = 0.6,
  });
  final ExamKindConfig unit;
  final ExamKindConfig midterm;
  final ExamKindConfig finalExam;

  /// 整卷至少这么多来自考试优先池。
  final double priorityPoolRatio;

  /// 重考排除最近几次出过的题。
  final int retakeExcludeRuns;

  /// 期末：后半册（不在 midtermUnitIds 中的单元）合计占比。
  final double finalLaterHalfShare;
}

/// 校验失败：[errors] 每条以路径开头，如 `units[0].kps[2].lessonId: 缺字段`。
class ExamSpecException implements Exception {
  ExamSpecException(this.errors);
  final List<String> errors;
  @override
  String toString() => 'ExamSpecException(${errors.join('; ')})';
}

/// 考试规格。
class ExamSpec {
  const ExamSpec({
    required this.editionId,
    required this.volume,
    required this.units,
    required this.midtermUnitIds,
    this.defaults = const ExamDefaults(),
    this.overrides = const {},
  });

  final String editionId;
  final String volume;
  final List<ExamUnit> units;
  final List<String> midtermUnitIds;
  final ExamDefaults defaults;

  /// key 为单元 id／`midterm`／`final`。
  final Map<String, ExamKindConfig> overrides;

  ExamUnit? unitById(String id) {
    for (final u in units) {
      if (u.unitId == id) return u;
    }
    return null;
  }

  ExamKindConfig configFor(ExamScope scope) {
    final o = overrides[scope.examId];
    if (o != null) return o;
    return switch (scope.kind) {
      ExamKind.unit => defaults.unit,
      ExamKind.midterm => defaults.midterm,
      ExamKind.finalExam => defaults.finalExam,
    };
  }

  /// 范围内的单元（保持 spec 顺序）。
  List<ExamUnit> unitsIn(ExamScope scope) {
    switch (scope.kind) {
      case ExamKind.unit:
        final u = unitById(scope.unitId!);
        return [if (u != null) u];
      case ExamKind.midterm:
        return units.where((u) => midtermUnitIds.contains(u.unitId)).toList();
      case ExamKind.finalExam:
        return units;
    }
  }

  /// 范围内的知识点（应用 onlyKpIds 过滤）。
  List<ExamKp> kpsIn(ExamScope scope) => [
        for (final u in unitsIn(scope))
          for (final k in u.kps)
            if (scope.onlyKpIds == null || scope.onlyKpIds!.contains(k.kpId)) k,
      ];

  /// 知识点所在单元。
  String? unitOfKp(String kpId) {
    for (final u in units) {
      for (final k in u.kps) {
        if (k.kpId == kpId) return u.unitId;
      }
    }
    return null;
  }

  ExamKp? kpById(String kpId) {
    for (final u in units) {
      for (final k in u.kps) {
        if (k.kpId == kpId) return k;
      }
    }
    return null;
  }
}

const _topKeys = {'editionId', 'volume', 'units', 'midtermUnitIds', 'defaults', 'overrides'};
const _unitKeys = {'unitId', 'kps'};
const _kpKeys = {'kpId', 'name', 'lessonId', 'weight'};
const _defaultsKeys = {
  'unit',
  'midterm',
  'final',
  'priorityPoolRatio',
  'retakeExcludeRuns',
  'finalLaterHalfShare',
};
const _cfgKeys = {'questionCount', 'suggestedMinutes'};

/// 解析并校验；有任何错误抛 [ExamSpecException]。
///
/// [knownKpIds]：知识点清单（取自 docs/data/*-lesson-kp-map.json）；给出时 spec 中的 kp 必须都在清单内。
ExamSpec parseExamSpec(Map<String, dynamic> json, {Set<String>? knownKpIds}) {
  final errors = <String>[];
  final spec = _parse(json, errors);
  if (spec != null) errors.addAll(_validateSpec(spec, knownKpIds));
  if (errors.isNotEmpty) throw ExamSpecException(errors);
  return spec!;
}

/// 只校验，返回错误列表（空表示通过）。
List<String> validateExamSpec(Map<String, dynamic> json, {Set<String>? knownKpIds}) {
  try {
    parseExamSpec(json, knownKpIds: knownKpIds);
    return const [];
  } on ExamSpecException catch (e) {
    return e.errors;
  }
}

void _unknown(Map<String, dynamic> m, Set<String> allowed, String path, List<String> errors) {
  for (final k in m.keys) {
    if (!allowed.contains(k)) errors.add('${path.isEmpty ? '' : '$path.'}$k: 未知字段');
  }
}

String? _str(Map<String, dynamic> m, String key, String path, List<String> errors) {
  final p = path.isEmpty ? key : '$path.$key';
  final v = m[key];
  if (v == null) {
    errors.add('$p: 缺字段');
    return null;
  }
  if (v is! String || v.trim().isEmpty) {
    errors.add('$p: 须为非空字符串');
    return null;
  }
  return v;
}

ExamKindConfig? _cfg(Object? raw, ExamKindConfig fallback, String path, List<String> errors) {
  if (raw == null) return fallback;
  if (raw is! Map<String, dynamic>) {
    errors.add('$path: 须为对象');
    return null;
  }
  _unknown(raw, _cfgKeys, path, errors);
  final qc = raw['questionCount'] ?? fallback.questionCount;
  final sm = raw['suggestedMinutes'] ?? fallback.suggestedMinutes;
  if (qc is! int || qc <= 0) {
    errors.add('$path.questionCount: 须为正整数');
    return null;
  }
  if (sm is! int || sm <= 0) {
    errors.add('$path.suggestedMinutes: 须为正整数');
    return null;
  }
  return ExamKindConfig(questionCount: qc, suggestedMinutes: sm);
}

ExamSpec? _parse(Map<String, dynamic> json, List<String> errors) {
  final before = errors.length;
  _unknown(json, _topKeys, '', errors);
  final edition = _str(json, 'editionId', '', errors);
  final volume = _str(json, 'volume', '', errors);

  final units = <ExamUnit>[];
  final rawUnits = json['units'];
  if (rawUnits is! List || rawUnits.isEmpty) {
    errors.add('units: 须为非空数组');
  } else {
    for (var i = 0; i < rawUnits.length; i++) {
      final up = 'units[$i]';
      final ru = rawUnits[i];
      if (ru is! Map<String, dynamic>) {
        errors.add('$up: 须为对象');
        continue;
      }
      _unknown(ru, _unitKeys, up, errors);
      final unitId = _str(ru, 'unitId', up, errors);
      final kps = <ExamKp>[];
      final rawKps = ru['kps'];
      if (rawKps is! List || rawKps.isEmpty) {
        errors.add('$up.kps: 须为非空数组');
      } else {
        for (var j = 0; j < rawKps.length; j++) {
          final kp = '$up.kps[$j]';
          final rk = rawKps[j];
          if (rk is! Map<String, dynamic>) {
            errors.add('$kp: 须为对象');
            continue;
          }
          _unknown(rk, _kpKeys, kp, errors);
          final kpId = _str(rk, 'kpId', kp, errors);
          final name = _str(rk, 'name', kp, errors);
          final lessonId = _str(rk, 'lessonId', kp, errors);
          final w = rk['weight'] ?? 1;
          if (w is! num || w <= 0) {
            errors.add('$kp.weight: 须为正数');
            continue;
          }
          if (kpId != null && name != null && lessonId != null) {
            kps.add(ExamKp(kpId: kpId, name: name, lessonId: lessonId, weight: w.toDouble()));
          }
        }
      }
      if (unitId != null) units.add(ExamUnit(unitId: unitId, kps: kps));
    }
  }

  final mid = <String>[];
  final rawMid = json['midtermUnitIds'];
  if (rawMid is! List) {
    errors.add('midtermUnitIds: 缺字段或不是数组');
  } else {
    for (var i = 0; i < rawMid.length; i++) {
      final v = rawMid[i];
      if (v is String) {
        mid.add(v);
      } else {
        errors.add('midtermUnitIds[$i]: 须为字符串');
      }
    }
  }

  var defaults = const ExamDefaults();
  final rawDef = json['defaults'];
  if (rawDef != null) {
    if (rawDef is! Map<String, dynamic>) {
      errors.add('defaults: 须为对象');
    } else {
      _unknown(rawDef, _defaultsKeys, 'defaults', errors);
      final u = _cfg(rawDef['unit'], defaults.unit, 'defaults.unit', errors);
      final m = _cfg(rawDef['midterm'], defaults.midterm, 'defaults.midterm', errors);
      final f = _cfg(rawDef['final'], defaults.finalExam, 'defaults.final', errors);
      final pr = rawDef['priorityPoolRatio'] ?? defaults.priorityPoolRatio;
      final rr = rawDef['retakeExcludeRuns'] ?? defaults.retakeExcludeRuns;
      final fl = rawDef['finalLaterHalfShare'] ?? defaults.finalLaterHalfShare;
      if (pr is! num || pr < 0 || pr > 1) errors.add('defaults.priorityPoolRatio: 须在 0~1');
      if (rr is! int || rr < 0) errors.add('defaults.retakeExcludeRuns: 须为非负整数');
      if (fl is! num || fl <= 0 || fl >= 1) {
        errors.add('defaults.finalLaterHalfShare: 须在 0~1 之间（不含端点）');
      }
      if (u != null && m != null && f != null && pr is num && rr is int && fl is num) {
        defaults = ExamDefaults(
          unit: u,
          midterm: m,
          finalExam: f,
          priorityPoolRatio: pr.toDouble(),
          retakeExcludeRuns: rr,
          finalLaterHalfShare: fl.toDouble(),
        );
      }
    }
  }

  final overrides = <String, ExamKindConfig>{};
  final rawOv = json['overrides'];
  if (rawOv != null) {
    if (rawOv is! Map<String, dynamic>) {
      errors.add('overrides: 须为对象');
    } else {
      for (final e in rawOv.entries) {
        final c = _cfg(e.value, const ExamKindConfig(questionCount: 20, suggestedMinutes: 25),
            'overrides.${e.key}', errors);
        if (c != null) overrides[e.key] = c;
      }
    }
  }

  if (errors.length > before || edition == null || volume == null) return null;
  return ExamSpec(
    editionId: edition,
    volume: volume,
    units: units,
    midtermUnitIds: mid,
    defaults: defaults,
    overrides: overrides,
  );
}

List<String> _validateSpec(ExamSpec spec, Set<String>? known) {
  final errors = <String>[];
  final unitIds = <String>{};
  final kpIds = <String>{};
  for (var i = 0; i < spec.units.length; i++) {
    final u = spec.units[i];
    if (!unitIds.add(u.unitId)) errors.add('units[$i].unitId: 重复 ${u.unitId}');
    for (var j = 0; j < u.kps.length; j++) {
      final k = u.kps[j];
      if (!kpIds.add(k.kpId)) errors.add('units[$i].kps[$j].kpId: 重复 ${k.kpId}');
      if (known != null && !known.contains(k.kpId)) {
        errors.add('units[$i].kps[$j].kpId: ${k.kpId} 不在知识点清单内');
      }
    }
  }
  for (var i = 0; i < spec.midtermUnitIds.length; i++) {
    if (!unitIds.contains(spec.midtermUnitIds[i])) {
      errors.add('midtermUnitIds[$i]: ${spec.midtermUnitIds[i]} 不是已知单元');
    }
  }
  for (final key in spec.overrides.keys) {
    if (key != 'midterm' && key != 'final' && !unitIds.contains(key)) {
      errors.add('overrides.$key: 不是单元 id、midterm 或 final');
    }
  }
  // 配额大于题量：单元测试每个知识点至少 1 题；期中期末每个单元至少 1 题。
  for (var i = 0; i < spec.units.length; i++) {
    final u = spec.units[i];
    final n = spec.configFor(ExamScope.unit(u.unitId)).questionCount;
    if (u.kps.length > n) {
      errors.add('units[$i]: 知识点 ${u.kps.length} 个，超过单元测试题量 $n');
    }
  }
  final midUnits = spec.unitsIn(const ExamScope.midterm()).length;
  if (midUnits > spec.configFor(const ExamScope.midterm()).questionCount) {
    errors.add('midterm: 范围内单元 $midUnits 个，超过期中题量');
  }
  if (spec.units.length > spec.configFor(const ExamScope.finalExam()).questionCount) {
    errors.add('final: 单元 ${spec.units.length} 个，超过期末题量');
  }
  return errors;
}
