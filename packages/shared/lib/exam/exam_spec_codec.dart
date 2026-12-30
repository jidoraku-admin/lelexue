/// ExamSpec 的 JSON 解析与校验（S-82-a）。未知字段、缺字段一律拒绝，错误带路径。
library exam_spec_codec;

import 'dart:convert';

import 'exam_models.dart';

class ExamSpecFormatException implements Exception {
  ExamSpecFormatException(this.errors);
  final List<String> errors;
  @override
  String toString() => 'ExamSpecFormatException: ${errors.join('; ')}';
}

const _top = {'editionId', 'volume', 'units', 'midtermUnitIds', 'defaults'};
const _unitKeys = {'unitId', 'title', 'points'};
const _pointKeys = {'kpId', 'name', 'lessonId', 'weight', 'kpClass'};
const _defaultKeys = {
  'coreKpPerQuestion', 'unitCount', 'midtermCount', 'finalCount', 'unitMinutes', 'midtermMinutes', 'finalMinutes',
  'poolShare', 'poolFraction', 'excludeRecent', 'passScore', 'masterScore', 'wrongBoost',
  'finalSecondHalfShare',
};

ExamSpec parseExamSpec(String json) {
  final errs = <String>[];
  final Object? root;
  try {
    root = jsonDecode(json);
  } on FormatException catch (e) {
    throw ExamSpecFormatException(['JSON 无法解析：${e.message}']);
  }
  if (root is! Map<String, dynamic>) {
    throw ExamSpecFormatException(['根必须是对象']);
  }
  void unknown(Map m, Set<String> ok, String path) {
    for (final k in m.keys) {
      if (!ok.contains(k)) errs.add('$path.$k 是未知字段');
    }
  }

  unknown(root, _top, r'$');
  String? str(Map m, String k, String path) {
    final v = m[k];
    if (v is String && v.isNotEmpty) return v;
    errs.add('$path.$k 必填且为非空字符串');
    return null;
  }

  final editionId = str(root, 'editionId', r'$');
  final volume = str(root, 'volume', r'$');

  final units = <ExamUnit>[];
  final rawUnits = root['units'];
  if (rawUnits is! List || rawUnits.isEmpty) {
    errs.add(r'$.units 必填且不能为空');
  } else {
    for (var i = 0; i < rawUnits.length; i++) {
      final p = 'units[$i]';
      final u = rawUnits[i];
      if (u is! Map<String, dynamic>) {
        errs.add('$p 必须是对象');
        continue;
      }
      unknown(u, _unitKeys, p);
      final uid = str(u, 'unitId', p);
      final title = str(u, 'title', p);
      final pts = <ExamKnowledgePoint>[];
      final rawPts = u['points'];
      if (rawPts is! List || rawPts.isEmpty) {
        errs.add('$p.points 必填且不能为空');
      } else {
        for (var j = 0; j < rawPts.length; j++) {
          final pp = '$p.points[$j]';
          final k = rawPts[j];
          if (k is! Map<String, dynamic>) {
            errs.add('$pp 必须是对象');
            continue;
          }
          unknown(k, _pointKeys, pp);
          final kpId = str(k, 'kpId', pp);
          final name = str(k, 'name', pp);
          final lessonId = str(k, 'lessonId', pp);
          final w = k['weight'] ?? 1;
          if (w is! num || w <= 0) errs.add('$pp.weight 须为正数');
          final cls = k['kpClass'] == null ? ExamKpClass.core : ExamKpClass.fromCode('${k['kpClass']}');
          if (cls == null) errs.add('$pp.kpClass 只能是 A、B、C');
          if (kpId != null && name != null && lessonId != null && w is num && w > 0 && cls != null) {
            pts.add(ExamKnowledgePoint(
                kpId: kpId, name: name, lessonId: lessonId, weight: w.toDouble(), kpClass: cls));
          }
        }
      }
      if (uid != null && title != null) units.add(ExamUnit(unitId: uid, title: title, points: pts));
    }
  }

  final mids = <String>[];
  final rawMid = root['midtermUnitIds'];
  if (rawMid is! List || rawMid.isEmpty) {
    errs.add(r'$.midtermUnitIds 必填且不能为空');
  } else {
    for (final m in rawMid) {
      if (m is String) {
        mids.add(m);
      } else {
        errs.add(r'$.midtermUnitIds 元素须为字符串');
      }
    }
  }

  var defaults = const ExamDefaults();
  final rawDef = root['defaults'];
  if (rawDef != null) {
    if (rawDef is! Map<String, dynamic>) {
      errs.add(r'$.defaults 必须是对象');
    } else {
      unknown(rawDef, _defaultKeys, r'$.defaults');
      int? i(String k, int d) {
        final v = rawDef[k];
        if (v == null) return d;
        if (v is int && v > 0) return v;
        errs.add('\$.defaults.$k 须为正整数');
        return null;
      }

      double? dd(String k, double d, {double max = double.infinity}) {
        final v = rawDef[k];
        if (v == null) return d;
        if (v is num && v > 0 && v <= max) return v.toDouble();
        errs.add('\$.defaults.$k 须在 (0, $max] 内');
        return null;
      }

      const d = ExamDefaults();
      final uc = i('unitCount', d.unitCount), mc = i('midtermCount', d.midtermCount);
      final fc = i('finalCount', d.finalCount), um = i('unitMinutes', d.unitMinutes);
      final mm = i('midtermMinutes', d.midtermMinutes), fm = i('finalMinutes', d.finalMinutes);
      final ps = dd('poolShare', d.poolShare, max: 1), pf = dd('poolFraction', d.poolFraction, max: 1);
      final er = i('excludeRecent', d.excludeRecent), cq = i('coreKpPerQuestion', d.coreKpPerQuestion);
      final pass = i('passScore', d.passScore), mas = i('masterScore', d.masterScore);
      final wb = dd('wrongBoost', d.wrongBoost), fs = dd('finalSecondHalfShare', d.finalSecondHalfShare, max: 1);
      if (pass != null && mas != null && !(pass < mas && mas <= 100)) {
        errs.add(r'$.defaults 须满足 passScore < masterScore <= 100');
      }
      if (![uc, mc, fc, um, mm, fm, ps, pf, er, pass, mas, wb, fs, cq].contains(null)) {
        defaults = ExamDefaults(
          unitCount: uc!, midtermCount: mc!, finalCount: fc!, unitMinutes: um!, midtermMinutes: mm!,
          finalMinutes: fm!, poolShare: ps!, poolFraction: pf!, excludeRecent: er!, passScore: pass!,
          masterScore: mas!, wrongBoost: wb!, finalSecondHalfShare: fs!, coreKpPerQuestion: cq!,
        );
      }
    }
  }

  errs.addAll(_semantic(units, mids, defaults));
  if (errs.isNotEmpty) throw ExamSpecFormatException(errs);
  return ExamSpec(
    editionId: editionId!, volume: volume!, units: units, midtermUnitIds: mids, defaults: defaults,
  );
}

List<String> _semantic(List<ExamUnit> units, List<String> mids, ExamDefaults d) {
  final e = <String>[];
  final ids = <String>{};
  final kps = <String>{};
  for (final u in units) {
    if (!ids.add(u.unitId)) e.add('单元 ${u.unitId} 重复');
    for (final p in u.points) {
      if (!kps.add(p.kpId)) e.add('知识点 ${p.kpId} 重复');
    }
  }
  for (final m in mids) {
    if (!ids.contains(m)) e.add('midtermUnitIds 里的 $m 不在 units 中');
  }
  if (mids.length >= units.length && units.isNotEmpty) {
    e.add('midtermUnitIds 必须是上半册（少于全部单元）');
  }
  if (d.midtermCount < mids.length) e.add('期中题量少于期中单元数');
  if (d.finalCount < units.length) e.add('期末题量少于单元数');
  return e;
}

/// 题库校验报告：只读，不抛异常。
class ExamBankReport {
  ExamBankReport(this.errors, this.gaps);

  /// 必须修的问题（知识点没有任何题、题挂到范围外知识点）。
  final List<String> errors;

  /// 题库缺口：知识点可用题数 < 配额×3（建议补题，不阻塞）。
  final List<String> gaps;
}

ExamBankReport validateBank(ExamSpec spec, List<ExamQuestion> bank) {
  final errors = <String>[];
  final gaps = <String>[];
  final known = {for (final u in spec.units) for (final p in u.points) p.kpId: u.unitId};
  final byKp = <String, int>{};
  for (final q in bank) {
    for (final k in q.kpIds) {
      final unit = known[k];
      if (unit == null) {
        errors.add('题 ${q.id} 的知识点 $k 不在清单内（超纲）');
      } else if (unit != q.unitId) {
        errors.add('题 ${q.id} 标注单元 ${q.unitId}，但知识点属于 $unit');
      }
    }
    for (final k in q.kpIds) {
      byKp[k] = (byKp[k] ?? 0) + 1;
    }
  }
  // 决定 0097：核心点全部要能考到，每个点至少 2 题（重考不重复）；识记、了解点抽考，缺题只提示。
  for (final u in spec.units) {
    for (final p in u.points) {
      final n = byKp[p.kpId] ?? 0;
      final core = p.kpClass == ExamKpClass.core;
      if (n == 0) {
        (core ? errors : gaps).add('知识点 ${p.kpId}（${p.name}）没有任何题');
      } else if (n < 2) {
        (core ? errors : gaps).add('知识点 ${p.kpId}（${p.name}）只有 $n 题，至少 2 题才能重考不重复');
      } else if (core && n < 3) {
        gaps.add('知识点 ${p.kpId}（${p.name}）只有 $n 题，建议至少 3');
      }
    }
    final parts = spec.unitPartCount(u.unitId);
    if (parts > 1) {
      gaps.add('单元 ${u.unitId} 核心点放不下一份卷，分 $parts 次考');
    }
  }
  return ExamBankReport(errors, gaps);
}
