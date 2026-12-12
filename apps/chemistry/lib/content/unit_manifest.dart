import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

/// 单元清单（C2-00）：入口按清单生成，题目按单元号加载。
/// 新增单元只需在清单加一项并提供 chemistry_unit{N}_questions.json，不改代码。
const String unitManifestAssetPath = 'assets/data/chemistry_units.json';

/// 清单中的一个选择题题组入口。
class UnitQuestionSetEntry {
  const UnitQuestionSetEntry({
    required this.set,
    required this.quizTitle,
    required this.label,
    required this.review,
    this.safetyNotice,
    this.knowledgePointId,
    this.guideOpening,
    this.guideCleared,
  });

  /// 与题目数据文件中 `sets[].set` 对应。
  final String set;
  final String quizTitle;

  /// 入口按钮文字。
  final String label;

  /// 是否进入 3★ 复习题池。
  final bool review;
  final String? safetyNotice;

  /// 非空时只取题组中该知识点的题目（同一题组按知识点拆成多个入口）。
  final String? knowledgePointId;

  /// 向导开场与通关台词（可选）。
  final String? guideOpening;
  final String? guideCleared;
}

/// 清单中的一个单元。
class UnitManifestEntry {
  const UnitManifestEntry({
    required this.unit,
    required this.title,
    required this.questionSets,
  });

  final int unit;
  final String title;
  final List<UnitQuestionSetEntry> questionSets;
}

/// 解析单元清单；格式不合法时抛出 FormatException。
List<UnitManifestEntry> parseUnitManifest(String raw) {
  final root = jsonDecode(raw);
  if (root is! Map<String, dynamic>) {
    throw const FormatException('清单根节点必须是对象');
  }
  final units = root['units'];
  if (units is! List || units.isEmpty) {
    throw const FormatException('units 必须是非空数组');
  }
  final seen = <int>{};
  final result = <UnitManifestEntry>[];
  for (final u in units) {
    if (u is! Map<String, dynamic>) {
      throw const FormatException('units 的元素必须是对象');
    }
    final unit = u['unit'];
    final title = u['title'];
    final sets = u['questionSets'];
    if (unit is! int || title is! String || sets is! List) {
      throw const FormatException('单元字段类型不正确');
    }
    if (!seen.add(unit)) {
      throw FormatException('单元号重复：$unit');
    }
    final entries = <UnitQuestionSetEntry>[];
    for (final s in sets) {
      if (s is! Map<String, dynamic>) {
        throw FormatException('单元 $unit 含非法题组入口');
      }
      final set = s['set'];
      final quizTitle = s['quizTitle'];
      final label = s['label'];
      final review = s['review'] ?? false;
      final notice = s['safetyNotice'];
      final kp = s['knowledgePointId'];
      final opening = s['guideOpening'];
      final cleared = s['guideCleared'];
      if (set is! String ||
          quizTitle is! String ||
          label is! String ||
          review is! bool ||
          (notice != null && notice is! String) ||
          (kp != null && kp is! String) ||
          (opening != null && opening is! String) ||
          (cleared != null && cleared is! String)) {
        throw FormatException('单元 $unit 题组入口字段类型不正确');
      }
      entries.add(
        UnitQuestionSetEntry(
          set: set,
          quizTitle: quizTitle,
          label: label,
          review: review,
          safetyNotice: notice as String?,
          knowledgePointId: kp as String?,
          guideOpening: opening as String?,
          guideCleared: cleared as String?,
        ),
      );
    }
    result.add(
      UnitManifestEntry(unit: unit, title: title, questionSets: entries),
    );
  }
  return result;
}

/// 从资源包加载单元清单。
Future<List<UnitManifestEntry>> loadUnitManifest(AssetBundle bundle) async {
  return parseUnitManifest(await bundle.loadString(unitManifestAssetPath));
}
