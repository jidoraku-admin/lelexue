/// 每课「练」里的动手玩法清单（EN-T-386）。数据驱动：课号 → 游戏编号列表，
/// 来自 assets/data/lesson_play.json；代码里不写死某一课的内容。
library;

import 'dart:convert';

/// 解析 lesson_play.json 的 lessons 表；坏数据返回空表。
Map<int, List<String>> parseLessonPlay(String source) {
  try {
    final root = jsonDecode(source) as Map<String, dynamic>;
    final lessons = root['lessons'] as Map<String, dynamic>? ?? const {};
    return {
      for (final e in lessons.entries)
        if (int.tryParse(e.key) != null)
          int.parse(e.key): [for (final g in (e.value as List)) g as String],
    };
  } catch (_) {
    return const {};
  }
}

/// 课内练步骤改用动手玩法（EN-T-469）：步骤种类（word/listen/dialogue/quiz）→ 游戏编号。
/// 来自 lesson_play.json 的 stepGames；没写的步骤仍用原来的题目页。
Map<String, String> parseLessonStepGames(String source) {
  try {
    final root = jsonDecode(source) as Map<String, dynamic>;
    final m = root['stepGames'] as Map<String, dynamic>? ?? const {};
    return {for (final e in m.entries) e.key: e.value as String};
  } catch (_) {
    return const {};
  }
}

/// 某课单独指定的步骤玩法（EN-T-469）：课号 → 步骤种类 → 游戏编号，来自 lesson_play.json 的 stepGamesByLesson。
/// 用于某课本课内容不够一局时改用别的玩法，不拿后面课的内容凑数。
Map<int, Map<String, String>> parseLessonStepGamesByLesson(String source) {
  try {
    final root = jsonDecode(source) as Map<String, dynamic>;
    final m = root['stepGamesByLesson'] as Map<String, dynamic>? ?? const {};
    return {
      for (final e in m.entries)
        if (int.tryParse(e.key) != null)
          int.parse(e.key): {
            for (final g in (e.value as Map<String, dynamic>).entries)
              g.key: g.value as String,
          },
    };
  } catch (_) {
    return const {};
  }
}

/// 课页每课最多显示几个动手游戏（EN-T-513 减入口）：lesson_play.json 的 maxGames；缺省 2。
int parseLessonMaxGames(String source) {
  try {
    final root = jsonDecode(source) as Map<String, dynamic>;
    final v = root['maxGames'];
    return v is int && v >= 0 ? v : 2;
  } catch (_) {
    return 2;
  }
}

/// 游戏大厅不再显示的小游戏标题（EN-T-513）：lesson_play.json 的 hubOffline；坏数据返回空集。
Set<String> parseHubOffline(String source) {
  try {
    final root = jsonDecode(source) as Map<String, dynamic>;
    final m = root['hubOffline'] as List? ?? const [];
    return {for (final t in m) t as String};
  } catch (_) {
    return const {};
  }
}

/// 只在某个单元出现的课内玩法（EN-T-511）：lesson_play.json 的 playByUnit，单元键 → 课号 → 游戏编号。
/// 返回 [unitKey] 对应的 课号 → 游戏编号 表；没写返回空表。
Map<int, List<String>> parseLessonPlayForUnit(String source, String unitKey) {
  try {
    final root = jsonDecode(source) as Map<String, dynamic>;
    final byUnit = root['playByUnit'] as Map<String, dynamic>? ?? const {};
    final m = byUnit[unitKey] as Map<String, dynamic>? ?? const {};
    return {
      for (final e in m.entries)
        if (int.tryParse(e.key) != null)
          int.parse(e.key): [for (final g in (e.value as List)) g as String],
    };
  } catch (_) {
    return const {};
  }
}
