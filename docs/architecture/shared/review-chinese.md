# 语文题目审核执行（S-14-d）

【能力｜共通｜#23】关联 #853。依据：`review-publish-spec.md` 第 2、3 节（审核与发布规范 v1）、`question-model-chinese-audit.md`（S-13-d，六类题型登记）、决定 7.3(d)、0032、0003。
范围：只把规范落到语文；不改规范，不改语文题目内容（语文留 CH-11-a、CH-11-b）。

## 1. 提交（语文对话）

- 题目数据放 `apps/chinese/assets/data/`，PR 描述写明题量、来源页码（对照 `chinese-g3a-unit1-chars.json`）。
- 题型只用登记的六类：`chinese.match_char_pinyin`、`pick_by_radical`、`word_chain`、`timed_choice`、`fill_word`、`reading_choice`。出现新题型，先在 #23 提需求。
- 知识点编码 `chinese.g3a.u01.kNNN`；`unit` 写 `u01`，不写整数 1。

## 2. 自动校验（规范第 2 步）

PR 附以下命令的完整输出及 head sha：

```
cd packages/shared && flutter analyze && flutter test test/question
cd apps/chinese && flutter analyze && flutter test
```

通过条件：题目通过契约 v1 校验器；题目 id 在语文内唯一；同一知识点下题干不重复；未知字段拒绝。

## 3. 语文审核清单（审核泳道逐项核对）

| # | 检查项 | 依据 |
| --- | --- | --- |
| 1 | 字、拼音与 `chinese-g3a-unit1-chars.json` 逐字一致 | 决定 7.3(d) |
| 2 | 偏旁选字题：答案偏旁正确，干扰项不含同偏旁字 | `pick_by_radical` |
| 3 | 词语接龙：`params` 中链规则与 CH-07-a 定稿一致，`indexes` 全部可出 | `word_chain` |
| 4 | 句中选词、阅读题：只有一个正确选项；原创改写，不含课文原文 | 0003 |
| 5 | 阅读题 `params.passage` 与 `params.hint` 位置正确（question-model §3.6） | `reading_choice` |
| 6 | 配对题左右各不重复 | `match_char_pinyin` |
| 7 | 范围：PR 只改 `apps/chinese/` | docs/ownership.md |
| 8 | 校验输出的 head sha 与 PR head 一致 | 0018 |

## 4. 审核结论（写在 PR 下）

必含：核对题量与页码、head sha、范围检查、通过或不通过及理由（规范第 2 步第 3 项）。通过即合并（0032），提交者不得合并自己的 PR。不通过则语文开修复 PR，回到第 2 节。

## 5. 修订规则（沿用规范第 5 节开放项 2 的草案建议）

只改解析、来源页码等不影响答案的字段：审核改动部分。改题干、选项、答案或知识点编码：该题全文重审，版本号加一。

## 6. 未做

- 题库尚为旧格式，转契约 v1 在 CH-11-b；转换完成前，第 2 节的校验器步骤不适用于旧格式文件，仅执行第 3 节清单。
- 总监验收（S-14-i）与四科走查（S-14-h）另行。
