# C-R3 现象播放

【开发｜化学｜#3437】范围：e1–e4 与现象预测（u02、u03、u04、u06、u07，共 10 个预测加 4 个实验选择）。模板：沿用 `PredictionPage`，新增「现象播放」层。通用要求见 [README.md](README.md)。玩法类型：先猜后看的科学模拟。

## ①玩法规则与动手怎么学会
- 流程：读实验设置 → 先选预测 → 点「开始」看现象动画 → 对照预测；答错时高亮差异并解释原因，不扣分。
- 现象由数据里的 `phenomenonKey` 驱动；e1–e4 四个课内专用页合并为同一模板，改成只填数据。
- 动手学会：预测、观察、修正，是实验探究的基本功。

## ②文件结构与类名
- `lib/content/phenomenon_model.dart`：`PhenomenonScene{key, scenes:[{at, caption, layers}]}`、`parsePhenomenonScenes(String) → Map<String, PhenomenonScene>`；校验每个 `PredictionExperiment.phenomenonKey` 都有场景（不合法抛 `FormatException`）。
- `lib/slices/experiment/phenomenon_page.dart`：`PhenomenonPage({required PredictionExperiment experiment, required PhenomenonScene scene, void Function(bool correct)? onAnswered})`；`PhenomenonStage` 复用 `lib/slices/unit_animation` 画布。
- e1–e4（`lib/slices/e*_*`）改为数据驱动版本后退役，退役单独一步，保留旧页回退。
- `assets/rj/g9a/data/chemistry_phenomena.json`。
- 测试：`test/phenomenon_model_test.dart`、`test/phenomenon_page_test.dart`。

## ③状态管理
`StatefulWidget`；阶段 `predict → play → compare` 放页面 State；动画控制器随页面 dispose；`onAnswered` 沿用 `PredictionPage` 的回调语义，由外层计分。

## ④接口
共通同 README §B；题库：预测题（`predictions`，字段 `setup、options、answerIndex、explain、phenomenonKey`）。

## ⑤数据字段（新课只填）
`setup`、`options`、`answerIndex`、`explain`、`phenomenonKey`、`scenes[{at, caption, layers}]`。

## ⑥样板
`lib/slices/experiment/prediction_page.dart`。

## ⑦专属测试
- 全部题的 `phenomenonKey` 都有场景；缺失抛 `FormatException`。
- 未选预测时「开始」不可用；播放后出对照；答错不扣分。
- 场景无危险画面；每个场景有字幕。
- 只换数据：用 u06 的 fixture 喂同一页面。

## ⑧成长主线（不实现）
产出：「观察员」；读取：同单元「学」完成。事件名 `chemistry.phenomenon.compare_done`。
