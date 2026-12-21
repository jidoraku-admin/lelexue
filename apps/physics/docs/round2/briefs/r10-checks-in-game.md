# R10 概念/应用/读数选择关（13 关）→ 游戏内过关考验

依据：`../assessment.md` R10（选择关 1.8）。通用约定见 [README.md](README.md)。**依赖**：对应游戏页（R2–R9、R12）先有初稿；本页可在它们之前先做通用壳。样板：现有 `lib/choice_level_page.dart`（`ChoiceLevelPage`）及其测试 `test/choice_level_*_test.dart`。

## 1. 玩法与动手
13 个独立选择关（含 ch01 应用、ch02 概念/应用、ch03 温度概念/温度计读数、ch04 色散概念/应用、ch05 透镜概念/应用、ch06 概念/天平读数/密度计算/密度应用）不再是入口里的单独一关；改为**每个游戏结尾的「过关考验」**：玩完 5 个场景后弹 2–3 道题，题目取自原题库对应知识点。答对给小奖励；答错回到该场景再试一次，**不单独挂一整关**。

## 2. 文件结构与类名
- `lib/templates/template_checks.dart`：
  ```dart
  class CheckSpec { const CheckSpec({required this.bankId, required this.count, required this.knowledgeIds}); final String bankId; final int count; final List<String> knowledgeIds; }
  class TemplateChecks extends StatefulWidget { const TemplateChecks({super.key, required this.spec, required this.onPassed, this.source}); final CheckSpec spec; final VoidCallback onPassed; final String? source; }
  List<Map<String, dynamic>> pickChecks(List<Map<String, dynamic>> bank, CheckSpec spec, {int seed = 0}); // 按知识点各抽题，同一题型连续≤3
  ```
  内部复用 `ChoiceLevelPage` 的题目渲染与判题，不另造题型（0022）。
- 数据 `check_mapping.json`：`games[{gameId, bankId, count, knowledgeIds}]`，把原选择关 id→游戏 id 映射写成数据；入口 `lib/entry.dart` 按映射隐藏原独立选择关入口，**原关卡文件与题库不删**。

## 3. 状态管理
本地：`_index`、`_wrong`（答错题回放队列）、`_passed`；通过后只调一次 `onPassed`。掌握步骤、星级沿用原选择关口径，**映射不丢星**：原选择关已获星保留并显示。

## 4. 共通组件与接口
`LxButton`；`ChoiceLevelPage` 的题目渲染；题库文件：`ch01_application.json`、`ch02-sound-concept.json`、`ch02-sound-application.json`、`ch03-temperature-concept.json`、`ch03-thermometer-reading.json`、`ch04-dispersion-concept.json`、`ch04-application.json`、`ch05-lens-concept.json`、`ch05-lens-application.json`、`ch06-mass-density.json`、`ch06-balance-reading.json`、`ch06-density-calculation.json`、`ch06-density-application.json`。

## 5. 单元测试
`check_mapping.json` 覆盖全部 13 个题库且每个 `knowledgeIds` 在题库里存在；`pickChecks` 抽题数、同类连续 ≤3、种子可复现；答错回放；通过一次上报；已得星保留（回归 `choice_level_by_lesson_test.dart`）；入口隐藏独立选择关后章节解锁流程不变（回归 `chapter_progression_playtest_test.dart`）。

## 6. 不累七条
①2–3 题随时可停；②一屏一题；③无计时无扣血；④同题型连续 ≤3；⑤连错降档（回到游戏场景复习）；⑥通过先肯定；⑦无社交。

## 7. 来源与许可证
全部使用本仓库已有原创题库；不新增依赖。
