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

/// CH-163：单元页顶部「已完成 N / M 课」（与英语 EN-T-453 同一说法）。
/// 只说已学，不倒计时、不提落后、不排名。
String unitLearnedLabel(int completed, int total) =>
    '已完成 $completed / $total 课';

/// 课「已完成」：学完且练到 1 星（不要求闯）。数据不全时（别的单元）以练过任一步为近似。
bool lessonCompleted({required bool learned, required bool practiced}) =>
    learned && practiced;

/// CH-163：课学完＝学、练、闯都过；汉字工坊入口关闭时没有「闯」可玩，学且练过即算。
bool lessonFinished({
  required bool learned,
  required bool practiced,
  required bool challenged,
  required bool workshopEnabled,
}) => learned && practiced && (!workshopEnabled || challenged);

/// 单元是否完成：单元阅读已完成，且每课至少完成一个步骤。
/// 旧进度里七步全部完成的用户，每课各步骤均映射为已完成，因此不会被回退。
bool unitCompleteByLessons(Set<String> done, List<int> lessons) =>
    done.contains(chineseReadingStep) &&
    lessons.every(
      (l) => chineseLessonSteps.any((s) => lessonStepDone(done, l, s)),
    );

/// CH-205：课后题要点步骤名（计入「练」灯，不进六步星级）。
const String chineseAfterClassStep = 'afterclass';

/// CH-205：本课自己做完过任一练习步骤（六步或课后题要点）。只认 `lesson<N>.<step>` 新键，
/// 旧整单元步骤名不算，免得串到别的课（CH-182 ⑤）。
bool lessonPracticeDone(Set<String> done, int lesson) => [
  ...chineseLessonSteps,
  chineseAfterClassStep,
].any((s) => done.contains(lessonStepKey(lesson, s)));

/// 某课「单局最佳星」的事实键：`lesson<课>.best<星>`（与结算页同一口径 settlementStars，随进度上传）。
String lessonBestStarKey(int lesson, int stars) => 'lesson$lesson.best$stars';

/// 课卡显示的星（0–3）：单局最佳星；旧用户的旧值（[cumulative]，按知识点累计的聚合星）取较大者，只升不降。
int lessonBestStars(Set<String> done, int lesson, {required int cumulative}) {
  var best = cumulative.clamp(0, 3);
  for (var s = 3; s > best; s--) {
    if (done.contains(lessonBestStarKey(lesson, s))) return s;
  }
  return best;
}
