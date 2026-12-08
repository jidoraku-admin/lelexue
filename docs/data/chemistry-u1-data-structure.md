# 化学第一单元 JSON 数据结构确认（C1-02-a，CD-09）

【开发｜化学｜#1528】依据：`docs/architecture/shared/question-model.md`（S-13 契约 v1）、决定 0024（题目数据化）、0029 第 4 条（知识点编码）、0054（第一单元设计定稿）、现行数据 `apps/chemistry/assets/data/`（PR #327 及后续）。本文只确认结构，不改题目内容，不改代码。

## 1. 结论

沿用 #301 与英语样板的「信封 + 题目数组」结构；本轮不改现行数据文件，不动加载器。迁移到共通契约的字段映射在加载层（C1-02-b/c）内完成，数据文件改字段名另行排期。

## 2. 现行文件与结构

| 文件 | 用途 | 信封字段 | 题目数组 |
| --- | --- | --- | --- |
| `chemistry_unit1_questions.json` | 1★–3★ 选择题（U1A、U1B 及 -L2、-L3，共 6 组 × 6 题） | `unit`、`source`、`reviewStatus`、`safetyTip`、`sets[].set` | `sets[].questions[]`：`id`、`knowledgePointId`、`level`、`prompt`、`options`、`answerIndex`、`explanation` |
| `unit1_drop.json`、`unit1_drop_level2.json` | 变化分类（投放）玩法 | `unit`、`game`、`knowledgePointId`、`level`、`source`、`reviewStatus` | `questions[]`：`id`、`prompt`、`answer`（`chemical`/`physical`）、`explanation` |
| `unit1_match.json` | 仪器配对玩法 | 同上 | `rounds[]`：`items[]`（`instrument`、`use`、`explanation`）、`usesDisplayOrder` |

## 3. 与共通契约的字段映射

| 现行字段 | 共通字段 | 处理 |
| --- | --- | --- |
| `unit`（`chemistry.g9.v1.u01`） | `subject`=chemistry、`stage`=junior、`grade`=9、`volume`=1、`unit`=`u01` | 加载层由 `unit` 拆出，不在数据里重复 |
| `knowledgePointId` | `knowledgePoints[]` | 单值包成数组；编码已是 `chemistry.g9.v1.u01.kNNN`，符合 0029 第 4 条与 V5 |
| `level` | `level` | 原样（1–3 对应 1★–3★） |
| `prompt` | `stem.text` | 加载层包装 |
| `options[]`（字符串） | `options[].text` | 加载层包装 |
| `answerIndex` | `answer`=`{kind: choice, index}` | 加载层包装；选项文本须互不相同（V8） |
| `answer`（`chemical`/`physical`） | `answer`=`{kind: choice, index}` | 投放玩法登记为 `chemistry.drop_classify`，两个桶按固定顺序 `[chemical, physical]` 对应 index 0/1 |
| `rounds[].items` + `usesDisplayOrder` | `answer`=`{kind: pairs}` | 配对玩法登记为 `chemistry.match_instrument` |
| `explanation` | `explanation.text` | 加载层包装 |
| `source`（字符串）、`reviewStatus` | `source.origin`=`original`、`status`/`review` | 现为 `pending-human-review`，映射为 `pending_review`；真人审核通过前不得为 `published`（V14） |
| `id`（如 `u1a-q1`） | `id`，旧 id 入 `legacyId` | 按 question-model 5.2 迁移时保留旧 id |
| 缺失：`difficulty`、`version` | `difficulty`（1–5）、`version` | 加载层默认：`difficulty` 取 `level`，`version`=1；数据文件下次修订时补写 |

## 4. 化学题型注册（V6、V9）

| itemType | answer.kind | 对应文件 |
| --- | --- | --- |
| `chemistry.choose` | `choice` | `chemistry_unit1_questions.json` |
| `chemistry.drop_classify` | `choice` | `unit1_drop*.json` |
| `chemistry.match_instrument` | `pairs` | `unit1_match.json` |

答错后的引导提示（如有）放 `params.hint`（契约 3.6）。`safetyTip` 是单元级信封字段，不属于题目，不进入 `params`。

## 5. 校验要求（交 C1-02-b/c）

1. 题组标识、题目 id 在文件内不得重复。
2. 知识点编码符合 `chemistry.g9.v1.u01.kNNN`；第一单元现用 `k001`、`k002`。
3. `answerIndex` 落在 `options` 范围内；选项文本不重复。
4. 每个题组至少一题；等级 1–3。
5. 数据不得复制教材原文（`source` 注明原创）。
6. 上线前仍须真人审核与法务复核。

## 6. 自审（四个维度）

- 技术：不改文件、不改代码，映射集中在加载层；可由 C1-02-c 的单元测试覆盖。
- 趣味：题型沿用已有玩法，不增删。
- 故事：向导台词与安全提示不受影响。
- 吸引性：无变化。
