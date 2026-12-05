# 物理第一章题目字段映射（PH-110-a，物理-21，Refs #5 #575）

> 依据：`docs/architecture/shared/question-model.md`（S-13 契约 v1，#314）、决定 0022 第 2 条、0024、0029 第 4 条。
> 范围：P1–P4 与 Boss 的 Dart 题目常量如何写成数据。本文件只定映射，不迁移题目（迁移见 PH-110-b、PH-110-c）。
> 示例：`examples/ch01-p4-example.json`（P4 第 1 题，状态 `draft`），由 `test/ch01_question_mapping_test.dart` 校验。

## 1. 公共字段取值

| 契约字段 | 第一章取值 | 说明 |
| --- | --- | --- |
| `subject` | `physics` | |
| `stage` / `grade` / `volume` | `junior` / 8 / 1 | 人教版八年级上册 |
| `unit` | `u01` | 第一章机械运动（物理的「单元」即章） |
| `knowledgePoints` | P1 `physics.g8.v1.u01.k001`；P2 `…k002`；P3 `…k003`；P4 `…k004` | 格式采用 0029 第 4 条（契约 5.1 节的 `g8a` 写法已被 0029 取代）。编号为物理提议，由 D-12d 确认 |
| `id` | `physics.g8.v1.u01.i<NNN>`：P1 为 101 起，P2 为 201 起，P3 为 301 起，P4 为 401 起，Boss 正式题 501 起，Boss 备用题 601 起 | 与知识点编码分开（契约 5.2 节） |
| `level` | 1（第一章全部为 1★ 识别） | 契约允许学科自定 |
| `difficulty` | 1–2，由 PH-110-b/c 逐题标注 | |
| `source.origin` | `original` | 情境与数据原创；`reference` 写教材页码，不入库原文 |
| `version` / `status` | 1 / `draft` | 发布需真人审核记录（契约第 4 节），不在本任务内 |
| `explanation` | 现有解析文本；P1–P4 关卡中无解析的题，由 PH-110-b/c 补预写文本（0016） | 发布必填 |

## 2. 各题型映射

| 现有 Dart 类型（文件） | 题数 | `itemType` | `answer.kind` | 映射说明 |
| --- | --- | --- | --- | --- |
| `RulerQuestion`（`first_slice_questions.dart`，P1） | 5 | `physics.ruler_read` | `text` | `prompt`→`stem`；标准长度（`endCm − startCm`，两位小数）写成 `accepted: ["2.45 cm"]`。起止刻度 `startCm`、`endCm` 与容差是判题数据，写在 `params`（见第 3 节） |
| `SpeedQuestion`（`p2_speed_questions.dart`，P2） | 5 | `physics.speed_value` | `text` | `accepted` 写标准速度的规范串（如 `"0.5 m/s"`）；`distanceM`、`timeS` 写在 `params`；判题沿用 `judgeSpeedAnswer`，不对 `accepted` 做字符串比对 |
| `UniformQuestion`（`p3_uniform_questions.dart`，P3） | 5 | `physics.motion_classify` | `choice` | `options` 固定为「匀速」「变速」；`index` 由 `classifyMotion(cumulativeM)` 得出并写入数据；`intervalS`、`cumulativeM` 写在 `params`。迁移测试须核对 `index` 与 `classifyMotion` 结果一致 |
| `FrameQuestion`（`p4_frame_questions.dart`，P4） | 5 | `physics.choice` | `choice` | 直接映射：`prompt`→`stem`，`options`→`options`，`correctIndex`→`answer.index` |
| `BossQuestion`（`ch01_boss_questions.dart`，Boss 正式题） | 8 | `physics.choice` | `choice` | 同 P4；`point`（`p1`–`p4`）映射为 `knowledgePoints` 中对应的一项；`explanation` 直接映射 |
| `ch01BossReserve`（Boss 补救备用题，每知识点一道） | 4 | `physics.choice` | `choice` | 同上；以 `params.role = "reserve"` 区分，不影响契约字段 |

Boss 的生命值与通过门槛属于 PH-108-b 参数，不进题目文件。

## 3. 契约未覆盖之处（提给 #23）

1. 契约 3.3 节要求特殊题型的额外判题数据放进学科 `itemType` 注册表，但没有说明每道题的参数（如 P3 的路程序列）放在题目的哪个字段。物理提议：题目文件增加可选字段 `params`（对象），结构由 `itemType` 在物理注册表中定义，共通校验器不解释其内容。#23 回复前，示例文件不含 `params`（示例是纯选择题）。
2. P1、P2 的答案是数值加单位，现用 `text` 种类承载规范串；如果共通希望有 `number` 种类，由 #23 决定，物理不自行扩展五种结构。
3. 物理侧 `itemType` 登记（V6、V9）：`physics.choice`、`physics.ruler_read`、`physics.speed_value`、`physics.motion_classify`，答案种类见第 2 节。

## 4. 后续

- PH-110-b：P1 题目写入数据文件。PH-110-c：P2–P4 与 Boss。PH-110-d：加载器与单测。
- 目录与命名由物理决定（契约第 7 节第 5 条）：题库数据放 `assets/data/`，本文件的示例留在 `docs/examples/`，不打包。
