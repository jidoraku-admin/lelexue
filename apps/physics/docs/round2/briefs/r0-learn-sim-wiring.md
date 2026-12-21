# R0 学习屏 sim 接线与只读学习版（试点 1，修复）

依据：`../assessment.md` 第〇节、R0；决定 0081（先学后练）。通用约定见 [README.md](README.md)。

## 1. 玩法规则与动手怎么学会
学习关的「模拟」屏不是新游戏：它把本课对应的观测/工坊页做成**只读学习版**嵌进学习屏。学生在屏里拖滑杆、点档位、拖部件，画面实时变，**不判星、不记掌握事件、不扣不加任何东西**。「先猜再看」保留为一句提示文案，不强制提交。学完点「试一试」之外的任何入口都不会出现空白页。

## 2. 要解决的现状
`lib/entry.dart:474` 的 `simBuilder` 只认 `ch01_observation`，其余 simId 返回 `SizedBox.shrink()`（22 个 simId 全部空白）；`LearnSimView` 只登记 `ch01_observation_slope`。第一章第 1、2 课嵌的斜面小车与本课无关。

## 3. 文件结构与类名
- 新建 `lib/learn/learn_sim_registry.dart`：
  - `typedef LearnSimFactory = Widget Function(BuildContext context);`
  - `class LearnSimEntry { const LearnSimEntry({required this.simId, required this.pageKind, required this.dataFile, this.initialParams = const {}, this.hintKey}); final String simId; final String pageKind; final String dataFile; final Map<String, num> initialParams; final String? hintKey; }`
  - `List<LearnSimEntry> parseLearnSimRegistry(String source)`：缺字段、重复 simId、`pageKind` 不在已知集合均抛 `FormatException`。
  - `Widget buildLearnSim(LearnSimEntry e, {AnimationService? service})`：按 `pageKind` 返回嵌入页；未知 `pageKind` 返回带说明文字的 `LxEmptyState`，**不返回 `SizedBox.shrink()`**。
- 数据 `assets/pep/g8a/data/learn_sim_registry.json`：simId→{pageKind, dataFile, initialParams, hintKey}，覆盖 `learn/ch01～ch06.json` 里全部 simId（`grep -o '"simId": *"[^"]*"'` 取全集）。
- 改 `lib/entry.dart:474`：`simBuilder: (id) => _learnSimBuilder(id)`，查注册表，找不到走 `LxEmptyState`。
- `pageKind` 首批支持：`ch01_observation`（现有）、`ch02_pitch`、`ch03_melting`、`ch03_boiling`、`ch04_straight`、`ch04_reflection`、`ch04_mirror`、`ch04_refraction`、`ch05_lens_image`、`ch05_workshop`、`ch02_workshop`、`ch03_workshop`、`ch06_density`。各现有页加一个 `embedded`（默认 false，沿用 `Ch01ObservationPage.embedded` 的写法：不带 Scaffold、不回调判星）。
- 第一章第 1、2 课另需画面：量具读数（R2 的只读版，`pageKind: t3_gauge`）、参照物切换（R4 的只读版，`pageKind: t1_frame`）；两者在 R2、R4 完成前，注册表先指向 `ch01_observation` 并在数据中标 `placeholder: true`，测试对 placeholder 个数设上限并随 R2、R4 递减。

## 4. 状态管理
嵌入页自带 `StatefulWidget` 本地状态；不写 `ChapterProgress`/`SliceProgress`；离开屏即丢弃。数据加载走 `FutureBuilder` + `loadPhysicsString(physicsData(entry.dataFile))`；加载失败显示 `LxEmptyState`（文案键 `simLoadFailed`，在 `learn/ui.json` 补）。

## 5. 要调用的共通组件与接口
`LearnLessonPage.simBuilder: Widget Function(String simId)?`（现有，不改签名）；`AnimationService`/`buildPhysicsAnimationService()`（现有）；`LxEmptyState`、`LxButton`。题库接口：**不用**。

## 6. 样板
`lib/learn/learn_sim.dart` 的 `LearnSimView` 与 `Ch01ObservationPage(embedded: true)`。

## 7. 必须带的单元测试（`test/learn_sim_registry_test.dart`）
1. 注册表覆盖 `learn/ch01～ch06.json` 的**每一个** simId（读文件取全集比对，漏一个即失败）。
2. 解析：缺字段/重复 simId/未知 pageKind 抛 `FormatException`。
3. 对每个已登记 simId，`testWidgets` 构建 `buildLearnSim`，断言**找不到** `SizedBox` 空占位且存在预期 `Key('learn-sim-<simId>')`。
4. 只读：嵌入页操作（点档位/拖滑杆）后，注入的进度回调**零次调用**。
5. 加载失败显示 `simLoadFailed` 文案而不是空白。
6. 回归：`test/learn_*` 现有测试与 `ch01_observation_*` 全部仍通过。

## 8. 不累七条
①学习屏本来 3–6 屏，随时退出不丢进度；②一屏一个演示；③无计时无扣分，只读；④本屏无题（小检查另屏，沿用现有）；⑤不适用；⑥学完先出「本课要点」；⑦不新增社交与广告。

## 9. 来源与许可证
全部复用本仓库已有页面与原创数据，不引入新包；无需写 `docs/third-party.md`。

## 10. 验收
进入第二至第六章任一课的学习屏→点「试一试」→看到与该课知识对应、可操作、随操作变化的画面；全仓 `flutter analyze`、`flutter test` 通过。
