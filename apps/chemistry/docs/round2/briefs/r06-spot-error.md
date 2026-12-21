# C-R6 查错热点

【开发｜化学｜#3437】范围：`spotErrors`（U4-X4-1-a，数据已存在，缺页面）。模板：「查错热点」新增。通用要求见 [README.md](README.md)。玩法类型：找不同／热点。

## ①玩法规则与动手怎么学会
- 画面：一张实验图（如过滤装置），其中有若干错误处。学生点击自认为错误的地方；点对后该处圈出并画面纠正，显示 `explain`；点到没错的地方只提示「这里没问题，再找找」，不扣分。
- 全找出后完成。动手学会：知道规范是什么，才能挑出错在哪。

## ②文件结构与类名
- 沿用 `SpotErrorExperiment{id, safety, hotspots}`、`Hotspot{id, label, isError, explain}`（`lib/content/experiment_models.dart`）。需要坐标与纠正画面时，给 `Hotspot` 加可选字段 `rect{x,y,w,h}`、`fixSceneKey`，向后兼容（旧数据缺字段仍可解析，页面用列表式热点回退）。
- `lib/slices/experiment/spot_error_page.dart`：`SpotErrorPage({required SpotErrorExperiment experiment, void Function(bool allFound)? onFinished})`、`SpotStage`。
- 数据在 `assets/rj/g9a/data/chemistry_unit4_experiments.json`；插图放 `assets/rj/g9a/images/`。
- 测试：`test/spot_error_page_test.dart`，并在现有模型测试上增补。

## ③状态管理
`StatefulWidget`；已找出的热点 id 集合放页面 State；全部 `isError` 热点找出即完成。

## ④接口
共通同 README §B；题库：查错题（已有数据）。

## ⑤数据字段（新课只填）
`hotspots[{id, label, isError, explain, rect, fixSceneKey}]`、`safety`。

## ⑥样板
`lib/slices/experiment/prediction_page.dart`。

## ⑦专属测试
- 点所有 `isError` 热点后完成；点非错误热点不完成也不扣分。
- 旧数据（无 `rect`）仍能解析并以列表形式作答。
- 数据：至少一个 `isError`；热点 id 唯一。

## ⑧成长主线（不实现）
产出：「找茬」印章；读取：学完过滤相关课解锁。事件名 `chemistry.spot.all_found`。
