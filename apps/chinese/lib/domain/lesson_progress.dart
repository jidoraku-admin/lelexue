// CH-63-c：按课组织的进度口径（设计见 docs/product/chinese-lesson-organization.md 第 3 节）。
//
// 进度键 `lesson<N>.<step>` 写在原单元进度的 completedSteps 内，不新建存储；
// 旧进度的整单元步骤名（`match` 等）只读映射为「该单元每课对应步骤已完成」，不改写旧值。

/// 每课挂的六个掌握步骤（顺序即学习顺序）；阅读为单元级，不在其中。
const List<String> chineseLessonSteps = [
  'match',
  'radical',
  'wordchain',
  'sentence',
  'falling',
  'transfer',
];

/// 单元级阅读步骤名。
const String chineseReadingStep = 'reading';

/// 某课某步骤在进度里的键，如 `lesson4.match`。
String lessonStepKey(int lesson, String step) => 'lesson$lesson.$step';

/// 某课某步骤是否已完成：新键，或旧整单元步骤名（只读映射）。
bool lessonStepDone(Set<String> done, int lesson, String step) =>
    done.contains(lessonStepKey(lesson, step)) || done.contains(step);

/// 课星级：六步星级的平均向下取整，0–3。
int lessonStars(List<int> stepStars) {
  if (stepStars.isEmpty) return 0;
  final sum = stepStars.fold<int>(0, (a, b) => a + b);
  return (sum ~/ stepStars.length).clamp(0, 3);
}

/// 单元星级：各课星级的平均向下取整。
int unitStarsOf(List<int> lessonStarList) => lessonStars(lessonStarList);

/// 单元是否完成：单元阅读已完成，且每课至少完成一个步骤。
/// 旧进度里七步全部完成的用户，每课各步骤均映射为已完成，因此不会被回退。
bool unitCompleteByLessons(Set<String> done, List<int> lessons) =>
    done.contains(chineseReadingStep) &&
    lessons.every(
      (l) => chineseLessonSteps.any((s) => lessonStepDone(done, l, s)),
    );
