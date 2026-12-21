# R8 选择题页降级

【开发｜数学｜#4438】范围：全册 G1–G3（`Unit01Page` 通用选择题）。不重做玩法，随 R1–R7 逐单元切换。通用要求见 [README.md](README.md)。

## ①玩法规则与动手怎么学会
- 选择题不再是「练」的主体，降为每课末「小检查」与错题回练；「练」主体换成各单元操作玩法（R1–R7）。
- 无需动手，仍是选择；只缩短：每组不超过 5 题，答完回到该课的操作玩法。

## ②文件结构与类名
- 沿用 `lib/unit01/unit01_page.dart` 的 `Unit01Page`，不新建页面。
- 新增 `lib/learn/practice_plan.dart`：`PracticePlan{lessonId, mainGame(enum PlayKind), checkItemIds}`；`planFor(lessonId, Manifest) → PracticePlan`（纯函数，读课清单）。
- 改 `lib/learn/practice_shell.dart` 里「练」的入口：有操作玩法的课先进操作玩法，选择题放末尾「小检查」；没有操作玩法的课保持现状。
- 测试：`test/practice_plan_test.dart`；既有 `unit01_page_test.dart` 等保持通过。

## ③状态管理
`planFor` 纯函数；切换开关放数据（课清单里 `mainGame` 字段），随 R1–R7 上线逐单元打开，不用代码常量。

## ④接口
读 `lesson_manifest`（见 `test/lesson_manifest_test.dart` 的解析入口）；`observe_choice`／`apply_choice` 题库不变。

## ⑤数据字段（新课只填）
课清单中的 `mainGame`、`checkItemIds`、每组题数 `groupSize`（≤5）。

## ⑥样板
`lib/learn/practice_shell.dart`。

## ⑦专属测试
- 有 `mainGame` 的课先出操作玩法、选择题在末尾且 ≤5 题；无 `mainGame` 的课行为与现状一致（回归）。
- 小检查答错只回讲解入口，不扣分。

## ⑧成长主线
无新增产出。
