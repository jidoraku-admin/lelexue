# 英语题目审核执行（S-14-g）

【能力｜共通｜#23】关联 #860。依据：`review-publish-spec.md` 第 2、3 节（审核与发布规范 v1）、`question-bank.md` 第 3 节（英语抽检与查重参考值）、`packages/shared/test/question/english_items_test.dart`（S-13-g，英语题型登记）、决定 7.3(d)、0032。
范围：只把规范落到英语；不改规范，不改英语题目内容（留英语对话）。

## 1. 提交（英语对话）

- 题目数据放 `apps/english/assets/data/question_bank/`，PR 描述写明题量与来源页码（对照 `docs/data/english-g3a-*.json`）。
- 题型只用登记的五类：`choose`、`listen_choose`、`complete_dialogue`、`judge_passage`（均为 choice 答案）与 `transform`（text 答案）。出现新题型，先在 #23 提需求。
- 遗留：`transform` 目前同时含 text 与 sequence 两种答案，按单一登记会报 V9；英语拆为两个题型后，登记表随之更新（见英语题型登记测试）。
- 知识点编码 `english.g3.v1.u01.kNNN`；题目 id `english.g3.v1.u01.xNNN`；`level` 写 1–3（★）。

## 2. 自动校验（规范第 2 步）

PR 附以下命令的完整输出及 head sha：

```
cd packages/shared && flutter analyze lib test && flutter test test/question
cd apps/english && flutter analyze && flutter test
```

通过条件：题目通过契约 v1 校验器；题目 id 在英语内唯一；同一知识点下题干不重复；未知字段拒绝。

## 3. 英语审核清单（审核泳道逐项核对）

| # | 检查项 | 依据 |
| --- | --- | --- |
| 1 | 单词、句型与 `english-g3a-vocab.json`、`english-g3a-sentences.json` 逐项一致 | 决定 7.3(d) |
| 2 | 选择类题目：只有一个正确选项，选项互不相同，干扰项合理 | `question-bank.md` 第 3 节 |
| 3 | 听选题：音频引用在配音清单（`english-u1-voice-manifest.json`）内存在 | 英语 6.4 |
| 4 | 补全对话、判断短文：原创改写，不含课文原文；连续 8 个词与来源相同即打回 | `question-bank.md` 第 3 节 |
| 5 | 句型转换：`accepted` 覆盖合理写法；sequence 答案顺序唯一 | `transform` |
| 6 | 难度与 `level`（1★–3★）与三级范围标注一致 | 英语 3.2 |
| 7 | 范围：PR 只改 `apps/english/`（共通侧登记改动另走 #23） | docs/ownership.md |
| 8 | 校验输出的 head sha 与 PR head 一致 | 0018 |

## 4. 抽检与停批（学科配置，共通只校验有审核记录）

英语参考值：每周 5% 抽检；错误率超过 2% 暂停批次，重新进入第 2 节（`question-bank.md` 第 3 节、#7）。

## 5. 审核结论（写在 PR 下）

必含：核对题量与页码、head sha、范围检查、通过或不通过及理由（规范第 2 步第 3 项）。通过即合并（0032），提交者不得合并自己的 PR。不通过则英语开修复 PR，回到第 2 节。

## 6. 修订规则（沿用规范第 5 节开放项 2 的草案建议）

只改解析、来源页码等不影响答案的字段：审核改动部分。改题干、选项、答案或知识点编码：该题全文重审，版本号加一。

## 7. 未做

- 英语题库仍为旧格式（经 `adapt` 补齐字段后通过校验），迁移为契约 v1 原生格式在英语 9.2–9.6；迁移前第 3 节清单照常执行。
- 总监验收（S-14-i）与四科走查（S-14-h）另行。
