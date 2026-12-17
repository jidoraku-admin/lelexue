/// 向导台词（设计稿 docs/product/chemistry.md 第 4.5 节，原创，不引用教材原文）。
///
/// 台词在 assets/<版本>/<册>/data/guides.json（C-IN-22，H-11），代码只读，不写死台词与所属单元。
/// 通用向导（unit 为空）供各练习页使用；有 unit 的向导只在该单元使用。
/// 台词上线前须随题库由真人审核（#23 审核第 5 条），上线前须法务复核。
library;

import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';

String get guidesAssetPath => chemistryAssetPath('data/guides.json');

/// 一位向导：角色、所属单元（null 为通用）与台词。
class GuideCharacter {
  const GuideCharacter({
    required this.id,
    required this.name,
    required this.unit,
    required this.lines,
  });

  final String id;
  final String name;
  final String? unit;
  final Map<String, String> lines;

  String line(String key) => lines[key] ?? '';
}

/// 当前册的向导表。
class ChemistryGuides {
  const ChemistryGuides(this.characters);

  final List<GuideCharacter> characters;

  /// 当前册；入口加载后设置。未加载时台词为空串。
  static ChemistryGuides current = const ChemistryGuides([]);

  /// 通用向导（unit 为空的第一位）。
  GuideCharacter? get general {
    for (final c in characters) {
      if (c.unit == null) return c;
    }
    return null;
  }

  /// 某单元的向导（unit 与清单一致，如 u02）；没有则为 null。
  GuideCharacter? forUnit(String unit) {
    for (final c in characters) {
      if (c.unit == unit) return c;
    }
    return null;
  }

  static ChemistryGuides parse(String raw) {
    final list = (jsonDecode(raw) as Map<String, dynamic>)['guides'] as List;
    return ChemistryGuides([
      for (final e in list.cast<Map<String, dynamic>>())
        GuideCharacter(
          id: e['id'] as String,
          name: e['name'] as String,
          unit: e['unit'] as String?,
          lines: (e['lines'] as Map<String, dynamic>).cast<String, String>(),
        ),
    ]);
  }
}

/// 读取向导台词并设为当前；读取失败时保持原状（台词为空，不影响作答）。
Future<void> loadGuides(AssetBundle bundle) async {
  try {
    ChemistryGuides.current = ChemistryGuides.parse(
      await bundle.loadString(guidesAssetPath),
    );
  } catch (_) {}
}

String _general(String key) => ChemistryGuides.current.general?.line(key) ?? '';

/// 通用向导：开场（每个练习页第一题之前显示）。
String get guideOpeningLine => _general('opening');

/// 仪器配对答错时的原理点评（C1-03-d）：按用途记仪器，不扣分。
String get guideMatchWrongLine => _general('matchWrong');

/// 通用向导：出错（答错后显示，与原理解释一起给出，不扣分）。
String get guideWrongLine => _general('wrong');

/// 2★ 下落选择答错时的原理点评（C1-05-d）。
String get guideLevel2WrongLine => _general('level2Wrong');

/// 通用向导：通关（练习页全部答完后显示）。
String get guideClearedLine => _general('cleared');

/// 通用向导：固定安全提示（每个练习页每一题顶部显示，设计稿第 4.5 节）。
String get guideSafetyLine => _general('safety');

/// 第二单元向导：开场。
String get unit2OpeningLine =>
    ChemistryGuides.current.forUnit('u02')?.line('opening') ?? '';

/// 第二单元向导：通关。
String get unit2ClearedLine =>
    ChemistryGuides.current.forUnit('u02')?.line('cleared') ?? '';
