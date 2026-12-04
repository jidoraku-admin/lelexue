# 英语题型模板定稿（三年级上册，WBS 2.1，英语-07）

- 关联：#2、#566；WBS `docs/planning/wbs-english-final-2026-12-03.md` 2.1
- 依据：`english.md` §1.3（模板只描述结构，不含原文）、`english-question-bank.md` §2（选题与星级用途）、`english-features.md`（五类题型）、`docs/architecture/shared/question-model.md`（字段、`level`、答案结构）
- 范围：第一单元五类题型的模板；Unit 2、3 只复用，不新增（0025）

## 1. 选题规则

1. 每道题只对应 1 个知识点，`knowledgePoints` 写完整编码（`english.g3.v1.u01.k<seq>`）。
2. 每个知识点三个星级都要有题，合计不少于 20 题（WBS 3.x 覆盖率要求）。
3. 题目只使用教材词表与句型内的词（课标外的词不进入题干和选项）。
4. 题干只写原创句子，不抄教材原句；查重规则见 `english-question-bank.md` §2 第 4 条。

## 2. 星级用途（写入 `level`）

| level | 用途 | 说明 |
| --- | --- | --- |
| 1 | 识别 | 听或看后认出词、句；选项 3 个 |
| 2 | 应用 | 在语境中选择或改写；选项 3–4 个 |
| 3 | 迁移 | 新情境下运用，含两步推理或干扰项更接近；选项 4 个 |

`difficulty`（1–5）与 `level` 独立：同一星级内用 `difficulty` 区分先后，难度升降规则见 WBS 10.1。

## 3. 五类题型模板

| itemType | 名称 | 结构 | 答案 kind | 适用星级 | 评分 |
| --- | --- | --- | --- | --- | --- |
| `listen_choose` | 听选 | 播放词或句（`stem.audio`），选出对应的图或词 | `choice` | 1、2 | 每题 1 分 |
| `choose` | 选择 | 看图或文字题干，选出正确的词或句 | `choice` | 1、2、3 | 每题 1 分 |
| `complete_dialogue` | 补全对话 | 两句对话缺一句，选出恰当的一句 | `choice` | 2、3 | 每题 1 分 |
| `transform` | 句型转换 | 按提示把句子改成指定形式（词序题用排序） | `text` 或 `sequence` | 2、3 | 每题 1 分 |
| `judge_passage` | 短文判断 | 读 3–4 句短文，判断句子对错或选答案 | `choice` | 3 | 每题 1 分 |

通用字段要求：
- `stem`、`options`、`answer`、`explanation`、`source`、`knowledgePoints`、`level`、`difficulty` 全部必填；`explanation` 写「规则 + 正确用法 + 本题错在哪里」。
- 选项之间不得相同，正确答案位置随机，不固定在同一位置。
- `source` 写「人工编写，题型参考：某知识点」，不写外部原题出处。
- 听选类题目必须有 `stem.audio`，音频由 WBS 9.6 提供；没有音频的题不得发布。

## 4. 与已有数据的关系

- 现有 `unit1.json` 题目均为选择类（单选），对应 `choose` 与 `listen_choose` 的子集；`itemType` 与 `level` 字段随 WBS 9.2 题库迁移补写，本文不改数据。
- 题型编码为英语学科注册表的候选值，注册由 9.7 题型路由完成。

## 5. 验收

- 五类模板均给出结构、答案 kind、适用星级与评分；
- 每个模板可映射到共通题目契约的五种答案结构之一；
- 后继行（英语-08 查重、9.2 题库、9.3 组件）按本文执行。
