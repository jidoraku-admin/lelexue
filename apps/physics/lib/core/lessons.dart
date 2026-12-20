// 物理按课组织（PH-IN-8 设计、PH-IN-10 接入）：单元（章）→ 课（节）→ 该课掌握步骤。
// 课名与教材目录一致，只含目录标题，不含课文原文（0003/0012）。
// PH-IN-21：全部来自 catalog.json（core/catalog.dart），代码不再写死课名与映射。
import '../hub_texts.dart';
import 'catalog.dart';

/// 各章的课（节）标题，下标 0 为第 1 节。键为章号（从 1 起）。
Map<int, List<String>> get physicsLessons => {
  for (var i = 0; i < PhysicsCatalog.current.units.length; i++)
    i + 1: [for (final l in PhysicsCatalog.current.units[i].lessons) l.title],
};

/// 课标题，如「第 3 节 运动的快慢」。[lesson] 从 1 起。
String lessonTitle(int chapter, int lesson) => HubTexts.cached!.fill(
  'lessonNumberedTitle',
  {
    'n': lesson,
    'title': PhysicsCatalog.current.unit(chapter).lessons[lesson - 1].title,
  },
);

/// 本课学习目标（PH-IN-29）；目录没写或课号越界返回 null，学习关不显示。
String? lessonGoal(int chapter, int lesson) {
  final ls = PhysicsCatalog.current.unit(chapter).lessons;
  if (lesson < 1 || lesson > ls.length) return null;
  final g = ls[lesson - 1].goal;
  return g.isEmpty ? null : g;
}

/// 关卡 id（levels.json）→ 所在课；合并题库的关卡挂在其首课，另一课由 [lessonExtra] 补入口。
Map<String, int> get dataLevelLesson => {
  for (final u in PhysicsCatalog.current.units)
    for (final l in u.levels) l.id: l.lesson,
};

/// 课键，如 `ch01-l3`（设计第 4 节）。
String lessonKey(int chapter, int lesson) =>
    '${PhysicsCatalog.current.unitKey(chapter)}-l$lesson';

/// 第一章 P1–P4 所在课（旧进度按旧关卡 id 映射到课，不丢进度）。
Map<String, int> get sliceLesson => {
  for (final u in PhysicsCatalog.current.units)
    for (final s in u.steps)
      if (s.type == 'slice') s.level!: s.lesson,
};

/// 步骤键：`<课键>:<步骤 id>`，如 `ch01-l3:p2`。
String lessonStepKey(int chapter, int lesson, String stepId) =>
    '${lessonKey(chapter, lesson)}:$stepId';

/// 合并题库在其余各课的入口。
Map<String, List<int>> get lessonExtra => {
  for (final u in PhysicsCatalog.current.units)
    for (final l in u.levels)
      if (l.extraLessons.isNotEmpty) l.id: l.extraLessons,
};
