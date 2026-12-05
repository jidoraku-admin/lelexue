# 数学第 1 单元题目字段映射（S-13-c / MA-04-a、MA-04-b，Refs #3 #23 #656）

> 依据：`docs/architecture/shared/question-model.md`（S-13 契约 v1，#314）、决定 0022 第 2 条、0029 第 4 条（知识点编码 `math.g3.v1.u01.kNNN`，0045 已采用）。
> 范围：本文件只定映射，不迁移数据、不改加载器。迁移见后续 PR（数据文件、`items_loader.dart`、`items_loader_test.dart`）。
> 示例：`examples/unit01-k001-example.json`（k001，状态 `draft`），由 `test/question_mapping_test.dart` 校验。

## 1. 公共字段取值

| 契约字段 | 数学第 1 单元取值 | 说明 |
| --- | --- | --- |
| `subject` / `stage` / `grade` / `volume` / `unit` | `math` / `primary` / 3 / 1 / `u01` | 人教版三年级上册第 1 单元 观察物体 |
| `id` | `math.g3.v1.u01.i001` 至 `i006` | 与知识点编码分开（契约 5.2 节）。现有以 `k00N` 作 id 的做法，迁移后 `k00N` 只用于 `knowledgePoints` |
| `legacyId` | 现有 id，如 `math.g3.v1.u01.k001` | 契约 5.2 节允许 |
| `knowledgePoints` | 对应 `["math.g3.v1.u01.k00N"]` | 与现有编码一致，不变 |
| `itemType` | `math.match_viewpoint`（k001、k004）；`math.observe_choice`（k002、k003、k005、k006） | 由现有 `game` 字段映射，登记见第 3 节 |
| `difficulty` | 1 | 第 1 单元 6 题均为基础识别 |
| `stem` | `text` 取现有 `prompt` | |
| `options` | `[answer, ...distractors]`，每项一个 `text` | 文件内顺序固定、答案在第 0 位；出题时的随机顺序由玩法代码负责 |
| `answer` | `kind = choice`，`index = 0` | 6 题均为单选 |
| `source.origin` | `original` | 原创，不复制教材原文（0003）；`reference` 写单元概括 |
| `version` / `status` | 1 / `draft` | 发布需真人审核记录（契约第 4 节），不在本任务内 |

## 2. `hint`（视视提示）的位置

契约没有 `hint` 字段，只有发布必填的 `explanation`（解析）。两者用途不同：`hint` 是答错后给的一句引导（不揭示答案），`explanation` 是答完后的讲解。**6 条已定稿的提示不能丢，也不能写进 `explanation`。**

数学提议：放进题目的可选字段 `params.hint`（与物理的 `params` 提议一致，共通校验器不解释其内容）。`explanation` 另由数学补 6 条预写文本（0016），迁移前补齐；草稿状态可缺省。

## 3. 契约未覆盖之处（提给 #23）

1. `params`：请共通确认「学科自定义可选字段，校验器忽略」，并确认 `params.hint` 可用；若共通在契约里增加 `hint` 字段，数学随之改。
2. `itemType` 登记（V6、V9）：`math.match_viewpoint`、`math.observe_choice`，答案种类均为 `choice`。
3. `level` 数学不使用（可选字段，省略）。

## 4. 迁移状态

- 已迁移（数学自行决定，属小事）：`apps/math/assets/data/` 与 `docs/data/` 的题目文件已改为契约结构，两份保持一致；`params.hint` 暂按本文第 2 节使用，共通如在契约增加 `hint` 字段再随之改。`items_loader.dart` 改读新结构，`Unit01Item` 对外接口不变，`unit01_page.dart` 与 judge 不改。

## 5. 后续（不在本任务）
- 补 6 条 `explanation`；总监审核后改 `published`（需真人审核记录）。
