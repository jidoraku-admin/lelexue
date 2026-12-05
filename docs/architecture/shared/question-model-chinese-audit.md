# 题目契约语文适配（S-13-d）

【能力｜共通｜#23】关联 #829。依据：question-model.md（契约 v1，S-13-b 已完成）、0022 第 2 条、0039、`apps/chinese/assets/data/chinese-unit1.json`。
范围：只登记题型与 `answer.kind` 的对应，并用回归测试证明校验器能承载；题目内容与录入留语文（CH-11-b1 至 b6）。

## 1. 语文题型登记（`chinese.<snake_case>`）

| itemType | 对应现有数据 | answer.kind | 说明 |
| --- | --- | --- | --- |
| `chinese.match_char_pinyin` | stepA_match | `pairs` | `[字, 拼音]`，左右各不重复 |
| `chinese.pick_by_radical` | 偏旁选字 | `choice` | 选项为字 |
| `chinese.word_chain` | stepB_cardplay | `multi` | `indexes` 为可出牌的手牌；链规则放 `params`（CH-07-a） |
| `chinese.timed_choice` | stepC_falling | `choice` | 限时由玩法层控制，不入契约 |
| `chinese.fill_word` | stepSentenceFill | `choice` | 句子放 `stem.text` |
| `chinese.reading_choice` | stepD_reading、stepTransfer | `choice` | 短文放 `params.passage`；提示放 `params.hint`（question-model §3.6） |

## 2. 字段对应

- 现有 `answerIndex` → `answer: {kind: choice, index}`；`options` 字符串 → `{text}`。
- `lesson` 课次 → `params.lesson`（int），共通不解释。
- 拼音、偏旁 → 放 `params`（`pinyin`、`radical`），不进共通字段。
- 知识点编码 `chinese.g3a.u01.kNNN`；`unit` 为 `u01`（现有数据为整数 1，录入时转换）。
- 题目原创，不含课文原文（0003）。

## 3. 结论

- 五种 answer 结构足以覆盖语文第一单元六类题型，无需扩展契约。
- 回归：`packages/shared/test/question/chinese_items_test.dart`。
- 未做：把 chinese-unit1.json 转为契约 v1（语文侧 CH-11-b）。
