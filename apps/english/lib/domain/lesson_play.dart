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
