# 题目契约物理适配（S-13-e）

【能力｜共通｜#23】关联 #835。依据：question-model.md（契约 v1）、0022 第 2 条、0029 第 4 条、`apps/physics/docs/ch01-question-mapping.md`（PH-110-a，#575）。
范围：登记物理第一章题型与 `answer.kind`，答复物理提出的三个问题，并用回归测试证明校验器能承载；题目迁移留物理（PH-110-b、PH-110-c）。

## 1. 物理题型登记

| itemType | answer.kind | 说明 |
| --- | --- | --- |
| `physics.choice` | `choice` | P4、Boss 正式题与备用题 |
| `physics.ruler_read` | `text` | P1，`accepted` 为规范串 |
| `physics.speed_value` | `text` | P2，判题沿用物理 `judgeSpeedAnswer` |
| `physics.motion_classify` | `choice` | P3，选项固定「匀速」「变速」 |

## 2. 对物理三个问题的答复

1. **`params` 字段**：采纳。题目可带可选字段 `params`（对象），结构由学科注册表按 `itemType` 定义；共通校验器只检查它是 JSON 对象（V2），不解释内容。
2. **数值加单位**：不新增 `number` 种类。五种 answer 结构不变，P1、P2 用 `text` 承载规范串；数值容差与单位换算由物理判题代码负责，参数放 `params`。
3. **物理 itemType 登记**：按第 1 节确认。

## 3. 知识点编码

使用 0029 第 4 条格式 `physics.g8.v1.u01.k00N`（V5 已于 #833 支持）。

## 4. 结论与未做

- 契约无需扩展。回归：`packages/shared/test/question/physics_items_test.dart`。
- 未做：把物理 Dart 常量转为契约 v1 数据（物理侧 PH-110-b、PH-110-c）。
