/// 「实验配方」玩法数据（C-IN-15，设计 docs/product/chemistry-learn-first-design.md 第 4 节）。
/// 配方内容在 assets/<版本>/<册>/data/recipes.json（C-IN-22，H-9），代码不写死课与文案；知识点依据课本内容提要自写，不含课本原文（0003/0012），待审核泳道核对。
/// 文案不含剂量与在家操作；错误只给温和文字，不出吓人画面（0043）。
library;

import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';

enum RecipeTier { basic, standard, advanced }

extension RecipeTierLabel on RecipeTier {
  String get label => switch (this) {
    RecipeTier.basic => '基础（有步骤提示）',
    RecipeTier.standard => '标准（提示可按需看）',
    RecipeTier.advanced => '提高（无提示，多一个干扰项）',
  };
}

class RecipeStep {
  const RecipeStep({
    required this.id,
    required this.prompt,
    required this.correct,
    required this.wrongs,
    required this.distractor,
    required this.hint,
    required this.nudge,
    required this.why,
  });

  final String id;
  final String prompt;
  final String correct;

  /// 基础、标准档出现的两个错误选项。
  final List<String> wrongs;

  /// 提高档多出的干扰项。
  final String distractor;
  final String hint;

  /// 选错后的温和提示（不出现吓人描述）。
  final String nudge;

  /// 选对后的一句为什么。
  final String why;
}

class Recipe {
  const Recipe({
    required this.lessonShortId,
    required this.title,
    required this.intro,
    required this.steps,
    required this.takeaway,
  });

  final String lessonShortId;
  final String title;
  final String intro;
  final List<RecipeStep> steps;

  /// 游戏结束的「你刚才用到的道理」（B1）。
  final List<String> takeaway;
}

/// 课短 id → 配方。
typedef RecipeLibrary = Map<String, Recipe>;

String get recipesAssetPath => chemistryAssetPath('data/recipes.json');

List<String> _strings(Object? v, String where) {
  if (v is! List || v.any((e) => e is! String)) {
    throw FormatException('配方：$where 必须是字符串数组');
  }
  return v.cast<String>();
}

String _str(Map<String, dynamic> m, String k, String where) {
  final v = m[k];
  if (v is! String || v.isEmpty) throw FormatException('配方：$where 缺少 $k');
  return v;
}

/// 解析并校验配方数据；格式不合法抛 FormatException。
RecipeLibrary parseRecipes(String raw) {
  final root = jsonDecode(raw);
  if (root is! Map<String, dynamic> || root['recipes'] is! List) {
    throw const FormatException('配方：recipes 必须是数组');
  }
  final out = <String, Recipe>{};
  for (final r in root['recipes'] as List) {
    if (r is! Map<String, dynamic>) {
      throw const FormatException('配方：条目必须是对象');
    }
    final lesson = _str(r, 'lessonShortId', 'recipe');
    if (out.containsKey(lesson)) throw FormatException('配方：课重复 $lesson');
    final steps = <RecipeStep>[];
    for (final s in (r['steps'] as List? ?? const [])) {
      if (s is! Map<String, dynamic>) {
        throw FormatException('配方：$lesson 的步骤必须是对象');
      }
      final id = _str(s, 'id', lesson);
      final wrongs = _strings(s['wrongs'], '$id.wrongs');
      if (wrongs.length != 2) throw FormatException('配方：$id 需要两个错误选项');
      steps.add(
        RecipeStep(
          id: id,
          prompt: _str(s, 'prompt', id),
          correct: _str(s, 'correct', id),
          wrongs: wrongs,
          distractor: _str(s, 'distractor', id),
          hint: _str(s, 'hint', id),
          nudge: _str(s, 'nudge', id),
          why: _str(s, 'why', id),
        ),
      );
    }
    if (steps.isEmpty) throw FormatException('配方：$lesson 没有步骤');
    out[lesson] = Recipe(
      lessonShortId: lesson,
      title: _str(r, 'title', lesson),
      intro: _str(r, 'intro', lesson),
      steps: steps,
      takeaway: _strings(r['takeaway'], '$lesson.takeaway'),
    );
  }
  return out;
}

/// 读取本册配方。
Future<RecipeLibrary> loadRecipes(AssetBundle bundle) async =>
    parseRecipes(await bundle.loadString(recipesAssetPath));
