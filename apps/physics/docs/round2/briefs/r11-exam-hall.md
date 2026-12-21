# R11 章 Boss、章复习 → 书院考场（§3.6.2）

依据：`../assessment.md` R11、第五节「单元考场」；`docs/planning/round2-play-and-explain-2026-12-21.md` §3.6.2。通用约定见 [README.md](README.md)。**样板：`lib/ch01_boss_page.dart`（`Ch01BossPage`）与 `lib/ch01_boss_logic.dart`**（常量 `bossMaxHp = 8`、`bossPassDamage = 6`、`enum BossPoint { p1, p2, p3, p4 }`、`BossQuestion(prompt, {point, options, correctIndex, explanation})`）。

## 1. 玩法与动手
Boss 仍是选择题，**不计入操作式目标**；换主题壳：考官「格物院先生」，答对出招（原「造成伤害」换成「出招」动画），题量与通过门槛不变。失败重修不掉级，结果页按知识点显示「回去温习哪一式」并带链接回对应游戏。复习并入「温故」：只加不扣、不单独占一关入口。不与其他孩子对战、不排名、不计时。

## 2. 文件结构与类名
- `lib/templates/exam_hall/exam_hall_page.dart`：`class ExamHallPage extends StatefulWidget { const ExamHallPage({super.key, required this.chapter, required this.onPassed, this.source}); final int chapter; final VoidCallback onPassed; final String? source; }`，六章共用一个页面，章差异只在数据。
- `lib/templates/exam_hall/exam_logic.dart`：`class ExamQuestion { prompt, pointId, options, correctIndex, explanation }`、`ExamResult judgeExam(List<bool> answers, {required int passDamage})`、`List<String> weakPoints(List<ExamQuestion> qs, List<bool> answers)`（返回要温习的知识点 id）。各章已有 `chNN_boss_logic.dart` 的常量与题目不删，数据由 `exam_hall.json` 引用同一题库文件（`ch0N-boss.json`）。
- 数据 `exam_hall.json`：`chapters[{chapter, examiner, realmName, bossBank, reviewBank, hp, passDamage}]`；考官与境界名只放数据（建议名见 `../assessment.md` 第五节，仅供参考，**定名以共通统一规则为准**）。
- 入口：`lib/entry.dart` 的 `_boss(int ch)` 改走 `ExamHallPage`，章 Boss 通过回调 `_bossPassed(ch)` 不变。

## 3. 状态管理
`_answers`、`_index`、`_phase`（exam/result）；失败不写任何扣减；通过后一次性回调。

## 4. 共通组件与接口
`LxButton`、结果页用现有 `physicsToast`（`lib/physics_toast.dart`）风格；题库：各章 `chNN-boss.json`、`chNN-review.json`，抽样按知识点覆盖。

## 5. 单元测试
`judgeExam` 在门槛 ±1 处；`weakPoints` 返回错题的知识点且去重；每章数据 `passDamage <= hp`；通过后章节解锁（回归 `chapter_progression_playtest_test.dart`、`ch0N_boss_test.dart` 全六章）；失败再试不改已得星；`testWidgets`：答题→结果页文案含「温习」链接键 `Key('exam-weak-<pointId>')`；无任何计时器（页面树中无 `Timer`/倒计时 widget，测试 `pump` 60 秒后状态不变）。

## 6. 不累七条
①考场一次 8–14 题，可退出，已答题存本地进度；②一屏一题；③无倒计时（注意：Boss 血条是「出招进度」不是玩家生命）；④同知识点连续 ≤3；⑤连错时提示回去温习，不强行降题；⑥通过先肯定，失败写「再来一次」不写「失败」；⑦无排名无对战。

## 7. 来源与许可证
原创主题壳，不引用任何现成游戏角色；不新增依赖。
