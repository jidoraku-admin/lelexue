# 数学题目审核执行（S-14-c）

【能力｜共通｜#23】关联 #861。依据：`review-publish-spec.md` 第 2、3 节（审核与发布规范 v1）、`question-model.md` 第 80 行（数学题型登记）、决定 7.3(d)、0032、0003。
范围：只把规范落到数学；不改规范，不改数学题目内容（数学题目留 apps/math）。

## 1. 提交（数学对话）

- 题目数据放 `apps/math/assets/data/`，PR 描述写明题量、来源页码（对照 `docs/data/math-g3-unit01-proofread.md` 与内部存档要点，仅内部核验，不入库原文）。
- 题型只用登记的两类：`math.match_viewpoint`、`math.observe_choice`，`answer.kind` 均为 `choice`。出现新题型，先在 #23 提需求。
- 知识点编码 `math.g3.v1.u01.kNNN`；`unit` 写 `u01`，不写整数 1。
- 当前题库 6 题（match_viewpoint 2、observe_choice 4），均为 `status=draft`；发布需审核记录。

## 2. 自动校验（规范第 2 步）

PR 附以下命令的完整输出及 head sha：

```
cd packages/shared && flutter analyze && flutter test test/question
cd apps/math && flutter analyze && flutter test
```

通过条件：题目通过契约 v1 校验器；题目 id 在数学内唯一；同一知识点下题干不重复；未知字段拒绝。

## 3. 数学审核清单（审核泳道逐项核对）

| # | 检查项 | 依据 |
| --- | --- | --- |
| 1 | 题干、答案与教材书页内部存档要点一致；题干为原创改写，不含教材原文 | 决定 7.3(d)、0003 |
| 2 | 选项只有一个正确，干扰项不与答案重复 | `choice` |
| 3 | 视角类题目：观察位置与题干方向无歧义（如「从左到右」已写明） | proofread 记录 |
| 4 | `params.hint`（视视提示）不直接给出答案 | question-model |
| 5 | `explanation` 已预写，且与答案一致 | 0016 |
| 6 | `legacyId` 与旧 k 编码一一对应，`knowledgePoints` 编码合规 | 0029 第 4 条 |
| 7 | 范围：PR 只改 `apps/math/`（及数学自有 docs） | docs/ownership.md |
| 8 | 校验输出的 head sha 与 PR head 一致 | 0018 |

## 4. 审核结论（写在 PR 下）

必含：核对题量与页码、head sha、范围检查、通过或不通过及理由。通过即合并（0032），提交者不得合并自己的 PR。不通过则数学开修复 PR，回到第 2 节。

## 5. 修订规则（沿用规范第 5 节开放项 2 的草案建议）

只改解析、来源页码等不影响答案的字段：审核改动部分。改题干、选项、答案或知识点编码：该题全文重审，版本号加一。

## 6. 未做

- 总监验收（S-14-i）与四科走查（S-14-h）另行。
- `status` 由 draft 转发布的操作与内容包（S-26）不在本行。
