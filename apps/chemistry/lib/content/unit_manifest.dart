import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';

/// 单元清单（C2-00）：入口按清单生成，题目按单元号加载。
/// 新增单元只需在清单加一项并提供 chemistry_unit{N}_questions.json，不改代码。
String get unitManifestAssetPath =>
    chemistryAssetPath('data/chemistry_units.json');

/// 清单中的一个选择题题组入口。
class UnitQuestionSetEntry {
  const UnitQuestionSetEntry({
    required this.set,
    required this.quizTitle,
    required this.label,
    required this.review,
    this.safetyNotice,
  });

  /// 与题目数据文件中 `sets[].set` 对应。
  final String set;
  final String quizTitle;

  /// 入口按钮文字。
  final String label;

  /// 是否进入 3★ 复习题池。
  final bool review;
  final String? safetyNotice;
}

/// 清单中的一个实验交互入口（CX-01，设计稿 §3）：id 与玩法类型。
class UnitExperimentEntry {
  const UnitExperimentEntry({
    required this.id,
    required this.kind,
    required this.label,
  });

  /// 与实验、搭建、排序数据中的 id 对应。
  final String id;

  /// prediction、variableControl、spotError、choice、match、build、sort。
  final String kind;
  final String label;
}

const Set<String> unitExperimentKinds = {
  'prediction',
  'variableControl',
  'spotError',
  'choice',
  'match',
  'build',
  'sort',
};

/// 清单中的一个单元。
class UnitManifestEntry {
  const UnitManifestEntry({
    required this.unit,
    required this.title,
    required this.questionSets,
    this.experiments = const [],
    this.thumbnail,
  });

  final int unit;
  final String title;
  final List<UnitQuestionSetEntry> questionSets;

  /// 本单元的新实验交互入口；没有则为空。
  final List<UnitExperimentEntry> experiments;

  /// 单元缩略图相对路径（相对本册 assets 根，如 images/units/unit01.svg）；缺省用学科主插画。
  final String? thumbnail;

  /// 缩略图完整资源路径；清单没给时回退学科主插画（视觉 v2 §4）。
  String get thumbnailAssetPath =>
      chemistryAssetPath(thumbnail ?? chemistryMainIllustration);
}

/// 学科主插画（相对本册 assets 根），单元缺图时的回退图。
const String chemistryMainIllustration = 'images/chemistry_main.svg';

/// 每课学习页配图的相对路径（相对本册 assets 根）：images/lessons/<课号>.svg，课号如 u02.l2。
/// 视觉 v2 §4「学习内容图」；缺图时调用方回退 [chemistryMainIllustration]。
String lessonArtRelativePath(String shortId) => 'images/lessons/$shortId.svg';

/// 课配图完整资源路径。
String lessonArtAssetPath(String shortId) =>
    chemistryAssetPath(lessonArtRelativePath(shortId));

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
      if (set is! String ||
          quizTitle is! String ||
          label is! String ||
          review is! bool ||
          (notice != null && notice is! String)) {
        throw FormatException('单元 $unit 题组入口字段类型不正确');
      }
      entries.add(
        UnitQuestionSetEntry(
          set: set,
          quizTitle: quizTitle,
          label: label,
          review: review,
          safetyNotice: notice as String?,
        ),
      );
    }
    final rawExperiments = u['experiments'] ?? const [];
    if (rawExperiments is! List) {
      throw FormatException('单元 $unit 的 experiments 必须是数组');
    }
    final experiments = <UnitExperimentEntry>[];
    final expIds = <String>{};
    for (final e in rawExperiments) {
      if (e is! Map<String, dynamic>) {
        throw FormatException('单元 $unit 含非法实验入口');
      }
      final id = e['id'];
      final kind = e['kind'];
      final label = e['label'];
      if (id is! String || kind is! String || label is! String) {
        throw FormatException('单元 $unit 实验入口字段类型不正确');
      }
      if (!unitExperimentKinds.contains(kind)) {
        throw FormatException('单元 $unit 实验类型未知：$kind');
      }
      if (!expIds.add(id)) {
        throw FormatException('单元 $unit 实验 id 重复：$id');
      }
      experiments.add(UnitExperimentEntry(id: id, kind: kind, label: label));
    }
    final thumb = u['thumbnail'];
    if (thumb != null && thumb is! String) {
      throw FormatException('单元 $unit 的 thumbnail 必须是字符串');
    }
    result.add(
      UnitManifestEntry(
        unit: unit,
        title: title,
        questionSets: entries,
        experiments: experiments,
        thumbnail: thumb as String?,
      ),
    );
  }
  return result;
}

/// 从资源包加载单元清单。
Future<List<UnitManifestEntry>> loadUnitManifest(AssetBundle bundle) async {
  return parseUnitManifest(await bundle.loadString(unitManifestAssetPath));
}
