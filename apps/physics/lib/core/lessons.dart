// 物理按课组织（PH-IN-8 设计、PH-IN-10 接入、PH-IN-21 目录数据化）：单元（章）→ 课（节）→ 该课掌握步骤。
// 课名、关卡所在课来自 catalog.json（PhysicsCatalog.current），本文件不再写死课本内容。
// 课名与教材目录一致，只含目录标题，不含课文原文（0003/0012）。
import 'catalog.dart';

/// 各章的课（节）标题，键为章号（从 1 起），列表下标 0 为第 1 节。
Map<int, List<String>> get physicsLessons => {
  for (var i = 0; i < PhysicsCatalog.current.unitCount; i++)
    i + 1: PhysicsCatalog.current.units[i].lessons,
};

/// 课标题，如「第 3 节 运动的快慢」。[lesson] 从 1 起。
String lessonTitle(int chapter, int lesson) =>
    '第 $lesson 节 ${PhysicsCatalog.current.lessonName(chapter, lesson)}';

/// 关卡 id（levels.json）→ 所在课；合并题库的关卡挂在其首课，另一课由 [lessonExtra] 补入口。
Map<String, int> get dataLevelLesson => {
  for (final u in PhysicsCatalog.current.units)
    for (final l in u.levels) l.id: l.lesson,
};

/// 课键，如 `ch01-l3`（设计第 4 节）。
String lessonKey(int chapter, int lesson) =>
    'ch${chapter.toString().padLeft(2, '0')}-l$lesson';

/// 第一章 P1–P4 所在课（旧进度按旧关卡 id 映射到课，不丢进度）。
Map<String, int> get sliceLesson => PhysicsCatalog.current.sliceLessons;

/// 步骤键：`<课键>:<步骤 id>`，如 `ch01-l3:p2`。
String lessonStepKey(int chapter, int lesson, String stepId) =>
    '${lessonKey(chapter, lesson)}:$stepId';

/// 合并题库在其余各课的入口（设计第 2 节：应用情境、声的利用/噪声、反射/成像、生活中的透镜/眼镜）。
Map<String, List<int>> get lessonExtra => {
  for (final u in PhysicsCatalog.current.units)
    for (final l in u.levels)
      if (l.extraLessons.isNotEmpty) l.id: l.extraLessons,
};
