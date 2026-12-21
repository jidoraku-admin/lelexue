# R9 补变化：找被挡住的方块

【开发｜数学｜#4438】范围：第 1 单元 2 课。模板 T1 积木视角（已有，`BlockScene`）。通用要求见 [README.md](README.md)。

## ①玩法规则与动手怎么学会
- 现状 6 题，规则单一（3.0 分）。补 ≥12 题，并加变体：
  - 已知两个方向的视图，求最少需要几块（拖块搭出最少方案）；
  - 已知两个方向的视图，求最多几块；
  - 拖块并看两个方向视图是否同时符合（实时对照）。
- 判定：两个方向的视图同时符合；「最少／最多」题另判块数等于数据里的 `target`。
- 玩法类型：同类视角搭建的变化关。

## ②文件结构与类名
- 扩展 `lib/build/occlusion_judge.dart`：`OcclusionItem` 新增 `goal(match|minBlocks|maxBlocks)` 与 `targetBlocks`，旧数据缺省 `match`（`test/occlusion_judge_test.dart` 保持通过）。
- `lib/build/occlusion_page.dart` 增加块数提示条；不新建页面。
- 数据：在现有第 1 单元 occlusion 数据上追加 ≥12 题（新文件 `math-g3-unit01-occlusion-more-items.json`，不改旧文件）。
- 测试：扩 `test/occlusion_judge_test.dart`、`test/occlusion_page_test.dart`。

## ③状态管理
同现有。最少／最多块数由判定文件枚举求解，不在页面算。

## ④接口
共通同 README §B；`BlockScene`、`frontView`、`leftView`、`topView`（`lib/dragbuild/drag_build_math.dart`）复用。

## ⑤数据字段（新课只填）
各列高度、要求的视图方向、目标（match／最少／最多）、目标块数。

## ⑥样板
`lib/build/occlusion_page.dart` 自身。

## ⑦专属测试
- 3×3 网格内最少、最多块数的枚举结果与数据 `targetBlocks` 一致；数据不自洽抛 `FormatException`。
- 两视图互相矛盾（无解）的数据不得进入题库。

## ⑧成长主线（不实现）
产出：视角卡（已有 G4 方案，此处只补题）。
