# R6 展开图折叠

【开发｜数学｜#4438】范围：第 1 单元 3 课（长方体纸盒的展开）。模板 T10 展开图折叠（新增）。通用要求见 [README.md](README.md)。

## ①玩法规则与动手怎么学会
- 画面：一张展开的平面图（6 个面片）和一个盒子的轮廓。学生把面片拖到盒子对应的面上折成盒；对不上的面落空并闪出「这一面还没盖住」。
- 先看到「每个面和哪几个面相邻」，再得出「相对的面的形状相同」。
- 判定：每个面片放到的目标面等于数据里的 `faces` 映射，允许数据列出的对称等价放法。
- 玩法类型：折叠展开图拼图。

## ②文件结构与类名
- `lib/build/net_judge.dart`：`NetItem{id, knowledgePointId, prompt, solid, faces, adjacency, equivalentPlacements, hint}`；`NetResult{correct, uncoveredFaces}`；`judgeNet`；`parseNetItems`。
- `lib/build/net_page.dart`：`NetPracticePage`，用 `DragBuildEngine`（6 个槽位对应盒子 6 面，部件为 6 个面片）。
- 数据：`assets/pep/g3a/data/math-g3-unit01-net-items.json`。测试：`test/net_judge_test.dart`、`test/net_test.dart`。

## ③状态管理
同样板；折叠动画只是视觉，判定不依赖动画状态。

## ④接口
共通同 README §B。题库：`variant: "net"`。该课现为 0 个搭建题，需新增 ≥8 题（含 3 种以上展开图形态、含「不能折成盒」的干扰图，判为不能）。

## ⑤数据字段（新课只填）
展开图各面相邻关系、目标几何体、面数。

## ⑥样板
`lib/build/length_page.dart`；有槽位映射的样板见 `lib/dragbuild/drag_build_math.dart`。

## ⑦专属测试
- 11 种正方体展开图的识别（数据驱动，不写死）；不能折成盒的干扰图判错。
- 对面形状相同的放法互换判对（`equivalentPlacements`）。
- 面数与 `solid` 不符的数据解析抛 `FormatException`。

## ⑧成长主线（不实现）
产出：「展开图」收藏卡一张。事件名 `math.net.done`。
