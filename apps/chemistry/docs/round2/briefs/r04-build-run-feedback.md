# C-R4 搭建加「试运行」反馈（试点）

【开发｜化学｜#3437】范围：搭建题 B2-1、B2-2、B4-4、B6-1、X4-4、X4-1、X5-1（7 题）。模板：沿用 DragBuildEngine，新增「运行反馈」层。通用要求见 [README.md](README.md)。玩法类型：搭建／拼装类。

## ①玩法规则与动手怎么学会
- 学生把部件拖进槽位装好装置，点「试运行」：装对则装置真的出现现象（气泡冒出、水位变化，用代码动画示意，无危险画面）；装错则在出错处标出「哪里漏了」（如漏斗下端在液面以上，气体跑掉的小动画）。
- 动手学会：现象由装配结果决定，不靠选择题；看到「漏气」才明白为什么要液封。
- 判定仍用 `DragBuildEngine.submit()`，在其结果上叠加运行结果：成功播成功现象，否则按 `failReasons` 逐条高亮对应槽位。放错不扣分，可无限重试（首次提交才计入掌握度，沿用现有逻辑）。

## ②文件结构与类名
- `lib/content/build_run_model.dart`：`BuildRunSpec{ok:RunScene, failReasons:List<FailReason>}`、`RunScene{sceneKey, caption}`、`FailReason{slotId, wrongPartId?, sceneKey, message}`；`parseBuildRunSpecs(String raw) → Map<String, BuildRunSpec>`（键为 build id；不合法抛 `FormatException`）；`resolveRun(BuildQuestion, Placements, BuildRunSpec) → RunOutcome{ok, scene, reasons}`。
- `lib/slices/f01_build/build_run_page.dart`：`BuildRunPage({required ChemistryScoring scoring, required BuildQuestion question, required BuildRunSpec run})`；`RunStage`（按 `sceneKey` 选代码动画，复用 `lib/slices/unit_animation` 的画布工具）。
- 现有 `build_page.dart` 保留；无 run 数据的题回退到 `BuildPage`。
- `assets/rj/g9a/data/chemistry_build_run.json`（按 build id 索引，不改原 build 数据）。
- 测试：`test/build_run_model_test.dart`、`test/build_run_page_test.dart`。

## ③状态管理
`StatefulWidget`，同 `BuildPage`；每题新建 `DragBuildEngine`；`RunOutcome` 与播放状态放页面 State，不用全局状态；掌握度走 `ChemistryScoring.recordAnswer`（仅 `attempt == 1`）。

## ④接口
共通同 README §B。题库：`itemType=build` 不变，`BuildQuestion` 不改字段，运行反馈独立文件，不动共通题目模型。

## ⑤数据字段（新课只填）
`buildId`、`ok{sceneKey, caption}`、`failReasons[{slotId, wrongPartId, sceneKey, message}]`。`sceneKey` 取自通用现象库（气泡、水位、漏气、变色），新课优先复用已有 key，缺 key 才新增一个动画。

## ⑥样板
`lib/slices/f01_build/build_page.dart` + `lib/content/build_loader.dart`；测试样板 `test/unit4_build_test.dart`。

## ⑦专属测试
- B2-1：装对试运行出 ok 场景；把 sl2 装成 p4 出「气体跑掉」并高亮 sl2；每个 `failReasons.slotId` 都是该题真实槽位。
- 7 题全部有 run 数据；`sceneKey` 都在场景库中。
- 重试不再 `recordAnswer`（首次提交才计入）。
- 页面树无危险画面关键词，保留「不在家操作」。

## ⑧成长主线（不实现）
产出：「装置师」进度、已点亮装置；读取：学完对应「学」后解锁试运行。事件名 `chemistry.build.run_ok`。
