import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';

/// 向导台词（设计稿 docs/product/chemistry.md 第 4.5 节，原创，不引用教材原文）。
///
/// 台词在 assets/<版本>/<册>/data/guides.json（C-IN-22，H-11），代码只读：
/// 通用向导（unit 为空）用于所有练习页，单元向导按所属单元取。
/// 台词上线前须随题库由真人审核（#23 审核第 5 条），上线前须法务复核。
class GuideSpec {
  const GuideSpec({
    required this.id,
    required this.name,
    required this.unit,
    required this.opening,
    required this.cleared,
    this.wrong = '',
    this.safety = '',
    this.matchWrong = '',
    this.level2Wrong = '',
  });

  final String id;
  final String name;

  /// 所属单元；null 表示通用向导。
  final int? unit;
  final String opening;
  final String cleared;
  final String wrong;
  final String safety;
  final String matchWrong;
  final String level2Wrong;
}

/// 当前册已加载的向导台词；入口启动时加载，未加载时为空（代码里不留课本相关文字）。
class ChemistryGuides {
  const ChemistryGuides(this.guides);

  final List<GuideSpec> guides;

  static ChemistryGuides current = const ChemistryGuides([]);

  /// 通用向导（unit 为空）。
  GuideSpec? get general {
    for (final g in guides) {
      if (g.unit == null) return g;
    }
    return null;
  }

  /// 第 n 单元的向导；没有则 null。
  GuideSpec? ofUnit(int n) {
    for (final g in guides) {
      if (g.unit == n) return g;
    }
    return null;
  }
}

String get guidesAssetPath => chemistryAssetPath('data/guides.json');

Never _bad(String msg) => throw FormatException('向导数据：$msg');

String _str(Map m, String k, String where, {bool required = true}) {
  final v = m[k];
  if (v == null && !required) return '';
  if (v is! String || v.isEmpty) _bad('$where 缺少 $k');
  return v;
}

/// 解析 guides.json。最多一个通用向导，它须有出错、安全提示等全部台词。
ChemistryGuides parseGuides(String source) {
  final root = jsonDecode(source);
  if (root is! Map || root['guides'] is! List) _bad('缺少 guides 列表');
  final out = <GuideSpec>[];
  for (final raw in root['guides'] as List) {
    if (raw is! Map) _bad('guides 条目应为对象');
    final id = _str(raw, 'id', 'guide');
    final unit = raw['unit'];
    if (unit != null && unit is! int) _bad('$id 的 unit 应为整数或空');
    final general = unit == null;
    out.add(
      GuideSpec(
        id: id,
        name: _str(raw, 'name', id),
        unit: unit as int?,
        opening: _str(raw, 'opening', id),
        cleared: _str(raw, 'cleared', id),
        wrong: _str(raw, 'wrong', id, required: general),
        safety: _str(raw, 'safety', id, required: general),
        matchWrong: _str(raw, 'matchWrong', id, required: general),
        level2Wrong: _str(raw, 'level2Wrong', id, required: general),
      ),
    );
  }
  if (out.where((g) => g.unit == null).length > 1) _bad('通用向导只能有一个');
  return ChemistryGuides(out);
}

/// 从数据文件加载并设为当前；读取或解析失败时保留原有内容。
Future<ChemistryGuides> loadGuides(AssetBundle bundle) async {
  try {
    ChemistryGuides.current = parseGuides(
      await bundle.loadString(guidesAssetPath),
    );
  } catch (_) {
    // 保留已有台词。
  }
  return ChemistryGuides.current;
}

String _g(String Function(GuideSpec g) pick) {
  final g = ChemistryGuides.current.general;
  return g == null ? '' : pick(g);
}

/// 通用向导：开场（每个练习页第一题之前显示）。
String get guideOpeningLine => _g((g) => g.opening);

/// 仪器配对答错时的原理点评（C1-03-d）：按用途记仪器，不扣分。
String get guideMatchWrongLine => _g((g) => g.matchWrong);

/// 通用向导：出错（答错后显示，与原理解释一起给出，不扣分）。
String get guideWrongLine => _g((g) => g.wrong);

/// 2★ 下落选择答错时的原理点评（C1-05-d）。
String get guideLevel2WrongLine => _g((g) => g.level2Wrong);

/// 通用向导：通关（练习页全部答完后显示）。
String get guideClearedLine => _g((g) => g.cleared);

/// 通用向导：固定安全提示（每个练习页每一题顶部显示，设计稿第 4.5 节）。
String get guideSafetyLine => _g((g) => g.safety);

/// 单元向导开场；该单元没有专属向导时退回通用向导。
String unitGuideOpening(int unit) =>
    ChemistryGuides.current.ofUnit(unit)?.opening ?? guideOpeningLine;

/// 单元向导通关；该单元没有专属向导时退回通用向导。
String unitGuideCleared(int unit) =>
    ChemistryGuides.current.ofUnit(unit)?.cleared ?? guideClearedLine;
