// 物理按课组织（PH-IN-8 设计、PH-IN-10 接入）：单元（章）→ 课（节）→ 该课掌握步骤。
// 课名与教材目录一致，只含目录标题，不含课文原文（0003/0012）。

/// 各章的课（节）标题，下标 0 为第 1 课。
const Map<int, List<String>> physicsLessons = {
  1: ['长度和时间的测量', '运动的描述', '运动的快慢', '速度的测量'],
  2: ['声音的产生与传播', '声音的特性', '声的利用', '噪声的危害和控制', '跨学科实践：制作隔音房间模型'],
  3: ['温度', '熔化和凝固', '汽化和液化', '升华和凝华', '跨学科实践：探索厨房中的物态变化问题'],
  4: ['光的直线传播', '光的反射', '平面镜成像', '光的折射', '光的色散'],
  5: ['透镜', '生活中的透镜', '凸透镜成像的规律', '眼睛和眼镜', '跨学科实践：制作望远镜'],
  6: ['质量', '密度', '测量液体和固体的密度', '密度的应用'],
};

/// 课标题，如「第 3 课 运动的快慢」。[lesson] 从 1 起。
String lessonTitle(int chapter, int lesson) =>
    '第 $lesson 课 ${physicsLessons[chapter]![lesson - 1]}';

/// 关卡 id（levels.json）→ 所在课；合并题库的关卡挂在其首课，另一课由 [lessonExtra] 补入口。
const Map<String, int> dataLevelLesson = {
  'ch01-application': 2,
  'ch02-sound-concept': 1,
  'ch02-sound-application': 3,
  'ch03-temperature-concept': 1,
  'ch03-thermometer-reading': 1,
  'ch04-dispersion-concept': 5,
  'ch04-application': 2,
  'ch05-lens-concept': 1,
  'ch05-lens-application': 2,
  'ch06-mass-density': 1,
  'ch06-balance-reading': 1,
  'ch06-density-calculation': 2,
  'ch06-density-application': 4,
};

/// 课键，如 `ch01-l3`（设计第 4 节）。
String lessonKey(int chapter, int lesson) =>
    'ch${chapter.toString().padLeft(2, '0')}-l$lesson';

/// 第一章 P1–P4 所在课（旧进度按旧关卡 id 映射到课，不丢进度）。
const Map<String, int> sliceLesson = {'p1': 1, 'p4': 2, 'p2': 3, 'p3': 3};

/// 步骤键：`<课键>:<步骤 id>`，如 `ch01-l3:p2`。
String lessonStepKey(int chapter, int lesson, String stepId) =>
    '${lessonKey(chapter, lesson)}:$stepId';

/// 合并题库在其余各课的入口（设计第 2 节：应用情境、声的利用/噪声、反射/成像、生活中的透镜/眼镜）。
const Map<String, List<int>> lessonExtra = {
  'ch01-application': [3, 4],
  'ch02-sound-application': [4],
  'ch04-application': [3],
  'ch05-lens-application': [4],
};
