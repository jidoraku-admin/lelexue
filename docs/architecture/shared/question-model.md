# 题目模型与校验契约 question-model（0022 草案 v0.1）

> 负责：共通对话（#23）。状态：草案，待项目总监定稿（stage:design-final）。定稿前不写 Dart 实现。
> 依据：`docs/decisions/0022-question-bank-shared-rules-subject-data-2026-12-02.md`（方案 C：数据分学科存储，题目模型与校验共通，游戏化规则不共通）。
> 关联：0009（功能复用、数据替换）、0016（第一版讲解使用预写解释文本）、0024（题目数据化）、#92（数据平台去重键依赖知识点编码）。
> 取代：`question-bank.md` 中的题目模型条目。该文件保留为历史草案，其中「共享题库服务」部分不再适用。

## 1. 范围

- **共通提供**：字段定义、取值范围、校验规则、审核状态机、版本规则，以及知识点编码格式。放在 `packages/shared`（定稿后实现）。
- **各学科提供**：题目数据文件（存放于各学科的数据目录）、题型注册（由学科定义 `itemType` 的含义）、游戏化使用方式。
- **不做**：共享题库服务、跨学科检索、题库存储。0022 §5 规定：先做规范与工具，只有第二个学科接入后才决定是否建设共享服务。
- **不含**：经验、等级、解锁、奖励规则（游戏化规则不共通）。

## 2. 题目字段

字段名为 JSON 键名。「必填」指发布（`published`）时必须存在；草稿可缺省，但校验器对草稿同样要求类型正确。

| 字段 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| `id` | string | 是 | 学科内唯一。组合键为 `(subject, id)`。格式见第 5 节 |
| `subject` | enum | 是 | `english` \| `math` \| `chinese` \| `physics` \| `chemistry` |
| `stage` | enum | 是 | `primary` \| `junior` \| `senior`（学段，与 README 第 1.2 节一致） |
| `grade` | int | 是 | 1–12 |
| `volume` | int | 是 | 册次：1 = 上册，2 = 下册 |
| `unit` | string | 是 | 单元编码，如 `u01`。由学科定义，与人教版目录一致 |
| `knowledgePoints` | string[] | 是 | 知识点编码列表，至少 1 个。格式见第 5 节 |
| `itemType` | string | 是 | 题型编码。由学科注册，共通只校验它是已注册的编码 |
| `level` | int | 否 | 认知层级。含义由学科定义（英语 1★–3★ 写入此字段）。共通只存取，不解释 |
| `lesson` | string | 否 | 课次编码，学科按课组织题目时使用（英语用，如 `lc011`）。共通只存取，不解释 |
| `difficulty` | int | 是 | 1–5，学科自定义的相对难度 |
| `stem` | Content | 是 | 题干，见第 3.1 节 |
| `options` | Content[] | 视题型 | 选择类题型必填，见第 3.2 节 |
| `answer` | Answer | 是 | 结构化标准答案，见第 3.3 节 |
| `explanation` | Content | 发布必填 | 解析。第一版使用预写文本，不由模型生成（0016） |
| `source` | Source | 是 | 来源，见第 3.4 节 |
| `version` | int | 是 | 从 1 开始。修改已发布题目时递增 |
| `status` | enum | 是 | `draft` \| `pending_review` \| `published` \| `retired`，见第 4 节 |
| `review` | Review | 发布必填 | 真人审核记录，见第 4 节 |
| `params` | object | 否 | 学科自定义的可选数据（2026-12-05 增补，答复 #23 数学 S-13-c）。校验器只检查它是 JSON 对象，不解释内容；内容由 `itemType` 的学科注册表约定。不得放入 `answer` 已能表达的信息 |

## 3. 结构类型

### 3.1 Content（题干、选项、解析）

```text
Content {
  id?: string          // 选项标识，供 sequence 等题型引用；同一题内唯一
  text?: string        // 文本
  audio?: string       // 音频资源 ID
  image?: string       // 图片资源 ID
}
```

- 至少提供一项。
- 只保存资源 ID，不保存 URL。资源 ID 与存储位置的映射由学科的资源清单负责。

### 3.2 选项

- `options` 为 Content 数组，长度 2–6。
- 选择类题型中，`answer` 的索引必须落在 `options` 范围内，且选项之间的 `text` 不得完全相同。

### 3.3 Answer（标准答案）

`answer.kind` 决定结构，共通只认下列五种：

| kind | 结构 | 用于 |
| --- | --- | --- |
| `choice` | `{ index: int }` | 单选 |
| `multi` | `{ indexes: int[] }`，去重，非空 | 多选 |
| `text` | `{ accepted: string[] }`，非空，每项非空 | 填空、拼写（学科负责判题的大小写与空格规则） |
| `pairs` | `{ pairs: [left, right][] }`，左右各不重复 | 连线、配对 |
| `sequence` | `{ order: string[] }`，与 `options` 的 `id` 一一对应 | 排序 |

- 学科可以为特殊题型定义额外的判题数据，但必须放进 `itemType` 对应的学科注册表，不得改变上述五种结构。
- 超出五种结构的玩法（如物理观测关的模拟）属于玩法代码，不进入题目模型，由学科实现。

### 3.6 `params` 与提示（hint）约定（2026-12-05 增补）

- 答错后的一句引导提示（不揭示答案）不是 `explanation`（答完后的讲解），契约暂不设独立 `hint` 字段；各学科统一放在 `params.hint`（string）。若日后多科都用，再升格为正式字段，届时由共通统一迁移。
- `itemType` 编码格式为 `<subject>.<snake_case>`，如 `math.match_viewpoint`；学科在自己目录登记并写明对应 `answer.kind`（V6、V9 据此校验）。数学登记的 `math.match_viewpoint`、`math.observe_choice` 均为 `choice`，共通认可。
- `level` 不使用的学科省略即可。
- `lesson`（2026-12-17 登记，S-55-a）为顶层可选字符串，不使用的学科省略；校验规则不变，其他未知顶层字段仍不放行。

### 3.4 Source（来源）

```text
Source {
  origin: string          // 来源类别：textbook_summary | original | teacher_authored | ...
  reference?: string      // 引用位置，如 "人教版三年级上册 第 87 页"
  generator?: string      // 生成方式，如 "manual"
  reviewedBy?: string     // 审核人标识（真人）
}
```

- 最小要求待法务确认（见第 7 节）。
- 教材原文不进入题目字段；题目为原创或经概括的表述（0003、0012）。

### 3.5 Review（真人审核记录）

```text
Review {
  reviewer: string        // 真人审核人标识
  result: "pass" | "reject"
  reviewedAt: string      // ISO 8601
  note?: string
}
```

- 发布前必须存在一条 `result = pass` 的记录（见第 4 节）。

## 4. 状态与版本

```text
draft → pending_review → published → retired
             │
             └→ draft（打回，记录原因）
```

- 进入 `published` 前必须有真人审核记录（`review.result = pass`）。这是上线的必经步骤（#7、项目说明）。
- 已发布题目的任何内容修改，必须生成新版本：`version + 1`，状态回到 `pending_review`。学习记录应引用 `(subject, id, version)`。
- `retired` 不可恢复为 `published`。需要重新发布时，新建版本。
- 抽检比例、查重规则由学科自行配置（英语参考值见 `question-bank.md` 第 3 节）。共通只校验「有审核记录」这一条。

## 5. 编码规则

### 5.1 知识点编码（决定 0029 第 4 条已定）

正式格式（校验器 V5 按此检查；旧式 `g{grade}{a|b}` 仍兼容）：

```text
{subject}.g{grade}.v{volume}.u{unit}.k{NNN}
```

- `v1` 为上册，`v2` 为下册，例如 `math.g3.v1.u01.k001`、`chemistry.g9.v1.u01.k001`。
- `unit` 为两位数字，`NNN` 为三位序号。
- 数据平台 #92 的去重键依赖本规则，定稿前不得变更。

**已对齐**：数学、化学现行数据已是此式；S-13-f 发现校验器原正则只收旧式，已改（见 PR）。

### 5.2 题目 id

- 与知识点编码分开。格式为 `{subject}.g{grade}{a|b}.u{unit}.i{NNN}`，学科内唯一。
- 已有 id 不改名。迁移旧 id 时保留旧 id 字段，新增 `legacyId`（可选）。

## 6. 校验规则

校验器返回全部错误，不在第一条错误处停止。

| 编号 | 规则 | 适用 |
| --- | --- | --- |
| V1 | 必填字段齐全（按第 2 节表格） | 所有状态；发布时加检 `explanation`、`review` |
| V2 | `subject`、`stage`、`status`、`answer.kind`、`source.origin` 取值在枚举内 | 所有状态 |
| V3 | `grade` 在 1–12；`volume` 为 1 或 2；`difficulty` 在 1–5 | 所有状态 |
| V4 | `stage` 与 `grade` 相容（如 primary 为 1–6，junior 为 7–9，senior 为 10–12） | 所有状态 |
| V5 | `knowledgePoints` 至少 1 项，每项符合第 5.1 节格式，且 `subject` 前缀一致 | 所有状态 |
| V6 | `itemType` 已在学科注册表中登记 | 所有状态 |
| V7 | `stem` 至少含一项内容 | 所有状态 |
| V8 | 选择类题型：`options` 长度 2–6；`answer` 索引在范围内 | 所有状态 |
| V9 | `answer.kind` 与 `itemType` 注册的结构一致 | 所有状态 |
| V10 | `text` 答案的 `accepted` 非空且无空串 | 所有状态 |
| V11 | 资源 ID 在学科资源清单中存在（仅校验存在性，不校验 URL） | 发布前 |
| V12 | `id` 在学科内唯一；`(subject, id, version)` 不重复 | 导入时 |
| V13 | 状态转换符合第 4 节状态机 | 状态变更时 |
| V14 | 发布时 `review.result = pass` 且 `review.reviewer` 为真人标识 | 发布前 |
| V15 | 修改已发布题目时 `version` 递增 | 更新时 |

- 校验规则只检查结构与流程，不判断题目内容是否正确。内容正确性由学科与真人审核负责。
- 文案中不得出现结果承诺，如「保证考试成绩」（0002、0006）。该项由审核流程检查，不由共通校验器判断。

## 7. 待确认

1. 各学科题型能否注册到同一 `itemType` 机制（五个学科对话确认）。
2. 知识点编码格式（第 5.1 节），以及数学现有编码是否迁移（数学对话、总监）。
3. `source` 的最小要求，包括版权与来源字段（法务复核）。
4. `level` 的取值是否由学科自定义（英语确认 1★–3★；其他学科待定）。
5. 数据文件的目录与命名由各学科决定；共通是否提供导入加载器，待第二个单元数据导入时再定。

## 8. 自审（四个维度）

| 维度 | 结论 |
| --- | --- |
| 技术 | 只定义契约与校验，不建服务、不建存储。字段与 0022 第 2 条一致。五种答案结构覆盖英语、数学、语文的现有题型，物理与化学的特殊题型通过学科注册表扩展。定稿后在 `packages/shared` 实现 |
| 趣味 | 不涉及玩家体验，本文件不设计玩法。玩法规则留在各学科（0022 第 3 条） |
| 故事 | 不涉及。题干与故事内容由各学科数据提供 |
| 吸引性 | 不涉及玩家端。对学科对话的可用性：字段与校验可直接用于第二单元的数据导入（0009 验收标准） |

**自审结论**：契约边界与 0022 一致。仍有第 7 节的待确认项，其中第 2 项会影响 #92，需总监定稿前确认。

## 9. 不在本草案内

- 共享题库服务、存储、检索接口（0022 第 5 条：暂不建设）。
- Dart 类型与校验器实现（定稿后另开 PR）。
- 内容服务（content，待排期）的内容包清单。
