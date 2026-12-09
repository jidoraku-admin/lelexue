# 审核与发布规范物理落地（S-14-e）

【能力｜共通｜#23】关联 #854。依据：`review-publish-spec.md` 第 2 节、`question-model-physics-audit.md`（S-13-e）、决定 7.3(d)、0032。
范围：把规范 v1 的提交、自动校验、审核三步落到物理第一章；题目数据迁移留物理（PH-110-b、PH-110-c，#575、#580）。

## 1. 物理 PR 提交要求

1. 只改 `apps/physics/`；题目数据 JSON 符合契约 v1，`itemType` 取自 `question-model-physics-audit.md` 第 1 节四类。
2. PR 描述写明题量、来源页码、head sha，并附校验与测试完整输出。
3. 知识点编码用 `physics.g8.v1.u01.k00N`（V5）。

## 2. 自动校验（共通提供，回归见测试）

| 步骤 | 函数 | 规则 |
| --- | --- | --- |
| 单题 | `validateQuestion(q, registry: physicsRegistry)` | V1–V11、V14 |
| 整批 | `validateUniqueness(items)` | V12 |
| 状态 | `validateTransition(before, after)` | V13、V15 |

任一失败即不进入审核（规范第 2 节第 2 步）。

## 3. 审核结论必含项（审核泳道在 PR 下写）

- 核对的题量与页码（对照原文或 PDF）。
- 校验输出对应的 head sha。
- 范围检查：只改 `apps/physics/`。
- 通过或不通过及理由；通过即合并（0032），提交者不得合并自己的 PR。

## 4. 修订规则（规范开放项 2 的建议，随总监定稿执行）

只改解析、来源页码：审核改动部分。改题干、选项、答案或知识点编码：该题全文重审，`version` 加一（V15）。

## 5. 真实数据校验（2026-12-09）

PH-110-b/c/e 已合并，第一章 6 个题库文件（P1–P4、Boss、复习，共 40 题）由 `physics_real_data_test.dart` 过单题校验与整批 V12 唯一性。题目 `status` 均为 `draft`，进入发布须按第 3 节走审核泳道。

## 6. 未做

- 审核泳道对真实题目的页码与答案核对（审核泳道执行，非共通）。
