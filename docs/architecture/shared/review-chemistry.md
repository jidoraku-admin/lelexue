# 化学题目审核执行（S-14-f）

【能力｜共通｜#23】关联 #867。依据：`review-publish-spec.md` 第 2、3 节（审核与发布规范 v1）、`question-model.md` 第 133–137 行（化学知识点编码）、决定 7.3(d)、0032、0003、0029。
范围：只把规范落到化学；不改规范，不改化学题目内容（化学题目留 apps/chemistry）。

## 1. 提交（化学对话）

- 题目数据放 `apps/chemistry/assets/data/`，PR 描述写明题量、来源（对照 `docs/data/chemistry-g9a-u*-summary.md` 要点，仅内部核验，不入库教材原文）。
- 现有数据（第一单元）：`chemistry_unit1_questions.json`（6 套共 36 题，选择题）、`unit1_match.json`（配对，6 组仪器与用途）、`unit1_drop_level2.json`（下落选择，6 题，答案为 `chemical`/`physical`）。均标 `reviewStatus=pending-human-review`。
- 遗留：三个文件仍是学科旧格式（`knowledgePointId`、`answerIndex`、`answer`），未转为契约 v1 的 items（`subject`、`knowledgePoints`、`answer.kind`）。迁移由化学对话在 `apps/chemistry/` 完成；迁移前，第 2 节的自动校验无法覆盖这些文件，审核先按第 3 节人工清单进行。
- 题型：选择题登记为 `choice`；配对、下落沿用玩法框架适配（S-09-g）的映射；出现新题型，先在 #23 提需求。
- 知识点编码 `chemistry.g9.v1.u01.kNNN`（0029）；`unit` 写 `u01` 形式。

## 2. 自动校验（规范第 2 步）

PR 附以下命令的完整输出及 head sha：

```
cd packages/shared && flutter analyze && flutter test test/question
cd apps/chemistry && flutter analyze && flutter test
```

通过条件：题目通过契约 v1 校验器（V5 已对齐 0029 编码，PR #833）；题目 id 在化学内唯一；同一知识点下题干不重复；未知字段拒绝。

## 3. 化学审核清单（审核泳道逐项核对）

| # | 检查项 | 依据 |
| --- | --- | --- |
| 1 | 题干、答案与教材要点一致；题干为原创改写，不含教材原文 | 决定 7.3(d)、0003 |
| 2 | 选择题只有一个正确选项，干扰项不与答案重复 | `choice` |
| 3 | 化学用语（物质名、仪器名、变化类型）准确；化学变化与物理变化的判断依据写进解析 | 学科准确性 |
| 4 | 涉及实验操作的题目：安全提示齐全且正确（如加热试管液体不超过容积三分之一），不引导学生在家做危险实验 | 0043、`safetyTip` |
| 5 | `explanation` 已预写，且与答案一致 | 0016 |
| 6 | `knowledgePoints` 编码合规，`level` 与题目难度一致 | 0029 |
| 7 | 范围：PR 只改 `apps/chemistry/`（及化学自有 docs） | docs/ownership.md |
| 8 | 校验输出的 head sha 与 PR head 一致 | 0018 |
| 9 | 通过后 `reviewStatus` 由 `pending-human-review` 改为审核结论；真人不参与 | 决定 7.3(d) |

## 4. 审核结论（写在 PR 下）

必含：核对题量与来源要点、head sha、范围检查、通过或不通过及理由。通过即合并（0032），提交者不得合并自己的 PR。不通过则化学开修复 PR，回到第 2 节。

## 5. 修订规则

沿用规范第 5 节开放项 2 的草案建议：只改解析、来源等不影响答案的字段，审核改动部分；改题干、选项、答案或知识点编码，该题全文重审，版本号加一。

## 6. 未做

- 化学题目向 items 格式迁移（化学对话，`apps/chemistry/`）。共通侧回归：`packages/shared/test/question/chemistry_review_flow_test.dart` 在测试内转换第一单元旧格式数据并通过校验（PR #1727；其后补入 `unit1_drop.json` 1★ 下落 6 题，下落共 12 题）。
- 四科走查（S-14-h）与总监验收（S-14-i）另行。
- `status` 由 draft 转发布的操作与内容包（S-26）不在本行。
