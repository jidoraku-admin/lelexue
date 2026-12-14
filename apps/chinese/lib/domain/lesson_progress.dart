// 按课组织的进度口径（CH-63-a 第 3 节，CH-63-c 落地）。
// 课内步骤键为 `lesson<N>.<step>`，写在原单元进度的 completedSteps 内，不新建存储。
// 旧进度的整单元步骤名（match、radical 等）只读映射为「该单元每课对应步骤已完成」，不改写。

/// 每课挂的六个步骤（阅读选择为单元级，不在其中）。
const List<String> chineseLessonSteps = [
  'match',
  'radical',
  'wordchain',
  'sentence',
  'falling',
  'transfer',
];

/// 课内步骤的进度键，如 `lesson4.match`。
String lessonStepKey(int lesson, String step) => 'lesson$lesson.$step';

/// 第 [lesson] 课的 [step] 是否已完成：新键或旧的整单元键任一存在即可。
bool lessonStepDone(Set<String>? done, int lesson, String step) =>
    done != null &&
    (done.contains(lessonStepKey(lesson, step)) || done.contains(step));

/// 单元是否完成。
/// 旧口径（整单元七步全完成）保留，已完成的用户不被回退；
/// 新口径：每课至少完成一个步骤，且单元阅读完成。
bool lessonUnitComplete(
  Set<String>? done,
  List<int> lessons,
  List<String> legacySteps,
) {
  if (done == null) return false;
  if (legacySteps.every(done.contains)) return true;
  if (!done.contains('reading') || lessons.isEmpty) return false;
  return lessons.every(
    (l) => chineseLessonSteps.any((s) => lessonStepDone(done, l, s)),
  );
}
