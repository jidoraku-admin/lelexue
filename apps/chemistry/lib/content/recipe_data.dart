// 「实验配方」玩法（C-IN-15，设计 docs/product/chemistry-learn-first-design.md 第 4 节）。
// 内容在 assets/<版本>/<册>/data/recipes.json，本文件只放模型与解析（H-9）。
// 第一单元样板两课；知识点依据课本内容提要自写，不含课本原文（0003/0012），待审核泳道核对。
// 文案不含剂量与在家操作；错误只给温和文字，不出吓人画面（0043）。
import 'dart:convert';

import 'chemistry_catalog.dart';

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

/// 当前册的配方，来自目录登记的数据文件（H-9，C-IN-22）。
List<Recipe> get recipes => chemistryCatalog.recipes;

/// 解析配方数据文件（recipes.json）；格式不合法时抛出 FormatException。
List<Recipe> parseRecipes(String raw) {
  final root = jsonDecode(raw);
  final list = root is Map<String, dynamic> ? root['recipes'] : null;
  if (list is! List) throw const FormatException('配方文件缺少 recipes 数组');
  String str(Map<String, dynamic> m, String k) {
    final v = m[k];
    if (v is! String || v.isEmpty) throw FormatException('配方字段缺失：$k');
    return v;
  }

  List<String> strs(Map<String, dynamic> m, String k) {
    final v = m[k];
    if (v is! List || v.any((e) => e is! String)) {
      throw FormatException('配方字段须为字符串数组：$k');
    }
    return v.cast<String>();
  }

  return [
    for (final r in list)
      if (r is! Map<String, dynamic>)
        throw const FormatException('配方元素必须是对象')
      else
        Recipe(
          lessonShortId: str(r, 'lesson'),
          title: str(r, 'title'),
          intro: str(r, 'intro'),
          takeaway: strs(r, 'takeaway'),
          steps: [
            for (final s in (r['steps'] is List ? r['steps'] as List : const []))
              if (s is! Map<String, dynamic>)
                throw const FormatException('配方步骤必须是对象')
              else
                RecipeStep(
                  id: str(s, 'id'),
                  prompt: str(s, 'prompt'),
                  correct: str(s, 'correct'),
                  wrongs: strs(s, 'wrongs'),
                  distractor: str(s, 'distractor'),
                  hint: str(s, 'hint'),
                  nudge: str(s, 'nudge'),
                  why: str(s, 'why'),
                ),
          ],
        ),
  ];
}

Recipe? recipeOfLesson(String lessonShortId) {
  for (final r in recipes) {
    if (r.lessonShortId == lessonShortId) return r;
  }
  return null;
}
