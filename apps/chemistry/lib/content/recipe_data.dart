import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';

/// 「实验配方」玩法数据（C-IN-15，设计 docs/product/chemistry-learn-first-design.md 第 4 节）。
/// 内容在 assets/<版本>/<册>/data/recipes.json（C-IN-22，H-9），代码只读；知识点依据课本内容提要自写，不含课本原文（0003/0012）。
/// 文案不含剂量与在家操作；错误只给温和文字，不出吓人画面（0043）。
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

String get recipesAssetPath => chemistryAssetPath('data/recipes.json');

Never _bad(String msg) => throw FormatException('配方数据：$msg');

String _str(Map m, String k, String where) {
  final v = m[k];
  if (v is! String || v.isEmpty) _bad('$where 缺少 $k');
  return v;
}

List<String> _strs(Map m, String k, String where) {
  final v = m[k];
  if (v is! List || v.any((e) => e is! String || e.isEmpty)) {
    _bad('$where 的 $k 应为非空字符串列表');
  }
  return v.cast<String>();
}

/// 解析并校验配方数据；格式不对抛 [FormatException]。
List<Recipe> parseRecipes(String json) {
  final root = jsonDecode(json);
  if (root is! Map || root['recipes'] is! List) _bad('缺少 recipes');
  final out = <Recipe>[];
  for (final r in (root['recipes'] as List)) {
    if (r is! Map) _bad('配方应为对象');
    final id = _str(r, 'lessonShortId', '配方');
    if (out.any((o) => o.lessonShortId == id)) _bad('课重复（$id）');
    final rawSteps = r['steps'];
    if (rawSteps is! List || rawSteps.isEmpty) _bad('$id 没有步骤');
    final steps = <RecipeStep>[];
    for (final s in rawSteps) {
      if (s is! Map) _bad('$id 步骤应为对象');
      final sid = _str(s, 'id', id);
      final wrongs = _strs(s, 'wrongs', sid);
      if (wrongs.length != 2) _bad('$sid 应有两个错误选项');
      steps.add(
        RecipeStep(
          id: sid,
          prompt: _str(s, 'prompt', sid),
          correct: _str(s, 'correct', sid),
          wrongs: wrongs,
          distractor: _str(s, 'distractor', sid),
          hint: _str(s, 'hint', sid),
          nudge: _str(s, 'nudge', sid),
          why: _str(s, 'why', sid),
        ),
      );
    }
    out.add(
      Recipe(
        lessonShortId: id,
        title: _str(r, 'title', id),
        intro: _str(r, 'intro', id),
        steps: steps,
        takeaway: _strs(r, 'takeaway', id),
      ),
    );
  }
  return out;
}

/// 读取本册配方；文件缺失或损坏时为空（只少「闯」入口，不影响学与练）。
Future<List<Recipe>> loadRecipes(AssetBundle bundle) async {
  try {
    return parseRecipes(await bundle.loadString(recipesAssetPath));
  } catch (_) {
    return const [];
  }
}

Recipe? recipeIn(List<Recipe> recipes, String lessonShortId) {
  for (final r in recipes) {
    if (r.lessonShortId == lessonShortId) return r;
  }
  return null;
}
