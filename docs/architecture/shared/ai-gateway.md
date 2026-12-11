# 共享 AI 网关 ai-gateway（接口设计 v0.3）

> 负责：共通对话（#23），WBS S-25-a。状态：设计稿，交审核泳道定稿后开发（S-25-b 起）。
> 依据：决定 0076（第一期接 Cloudflare Workers AI，只处理不含学生数据的请求）、0077（数据最小化、可迁移性）、0026、0033。
> 本版取代 v0.2：v0.2 的「所有调用固定走私有化模型、无外部通道」改为「按数据判定路由：无学生数据走第一期后端，有学生数据拒绝或走私有化后端」。

## 1. 目标

- 所有学科通过同一入口调用大模型，统一鉴权、限流、审计、降级（report-v3 第 3 节：业务服务不直接调用模型）。
- **学生数据只由私有化部署的模型处理**（项目说明）。含学生个人信息或作答数据的请求，绝不发往 Cloudflare 或任何外部后端。
- 后端用适配器隔离，换提供方只改配置，不改代码（0077 第 4 条）。

## 2. 分层

```text
学科服务 ──> AI 网关 ──┬─ 鉴权与配额（UserId、SubjectCode）
                       ├─ 学生数据判定（第 4 节）
                       ├─ 路由（第 5 节）
                       │    ├─ 通道 A：Cloudflare Workers AI 适配器（第一期，仅无学生数据）
                       │    └─ 通道 B：私有化适配器（第一期只留接口，返回 UNAVAILABLE）
                       ├─ RAG（按学科隔离的索引）
                       └─ 审计（只记元数据与字段名）与降级
```

## 3. 接口

```text
AI.complete(request) -> CompletionResult
AI.embed(subject, purpose, texts[]) -> Vector[]
AI.retrieve(subject, query, filter) -> Chunk[]
AI.reportFeedback(callId, rating, reason?) -> void      // 不含个人信息
```

```text
CompletionRequest {
  subject: SubjectCode        // 必填，用于隔离与审计
  purpose: string             // 用途编码，必须在用途白名单内（第 4 节）
  userId?: UserId             // 仅用于配额与审计，不进入 prompt
  prompt: { system?: string, messages: [{role, content}] }
  context?: { fields: string[] }   // 调用方声明 prompt 中嵌入的数据字段名（不是值）
  limits: { maxTokens, timeoutMs }
}

CompletionResult {
  callId: string
  status: OK | DEGRADED | REJECTED | UNAVAILABLE
  rejectReason?: FORBIDDEN_FIELD | STUDENT_DATA | PURPOSE_NOT_ALLOWED | QUOTA | AUTH
  channel?: A | B             // 实际通道，仅供审计，调用方无法指定
  text?: string
  usage?: { inTokens, outTokens }
}

Vector  = number[]            // 维度由配置的嵌入模型决定，响应附 model 与 dim
Chunk   = { chunkId, text, score, source }
```

- 调用方**不能选择通道、模型或后端**；`channel` 只出现在响应与审计里。
- `embed` 与 `retrieve` 同样走第 4、5 节的判定。第一期嵌入只用于素材与题库文本（无学生数据）。
- 不实现自由对话接口（0033；AI 内容策略另行确认）。

## 4. 学生数据判定与拒绝规则

网关用**用途白名单 + 字段名校验**两道判定，调用方的自我声明不作为唯一依据。

**用途白名单**（`purpose` → 数据类别，部署配置，后台可调）：

| 类别 | 用途编码示例 | 允许内容 |
| --- | --- | --- |
| `content`（无学生数据） | `item_gen`、`explain_gen`、`asset_text`、`story_gen`、`embed_content` | 题目、词表、教材文本、讲解稿；不得含任何学生字段 |
| `student`（含学生数据） | `hint`、`explain_for_attempt`、`feedback_for_answer` | 涉及某个学生的作答、错题、学情 |

**校验规则**：

1. `purpose` 不在白名单：`REJECTED/PURPOSE_NOT_ALLOWED`。
2. `context.fields` 或请求结构中出现禁止字段名（学生身份、真实姓名、学校、联系方式、家长信息、照片，以及作答记录 `answer`、`attempt`、`mastery`、`errorLog` 等作答数据字段）：`REJECTED/FORBIDDEN_FIELD`，记录一次校验失败（只记字段名）。
3. 用途类别为 `student`，或请求携带 `userId` 且字段含作答数据：视为学生数据请求，**不得走通道 A**。通道 B 可用则路由到 B；第一期 B 未接入，返回 `REJECTED/STUDENT_DATA`（调用方使用预置内容，见第 6 节）。
4. 对 `content` 类，网关另对 prompt 文本做模式扫描（手机号、证件号、邮箱、`userId` 格式串），命中则按规则 2 拒绝。扫描只作兜底，不替代调用方遵守白名单。
5. 冷启动期学生使用机构分配的匿名编号账号（0077 第 2 条），匿名编号同样视为学生标识，不得出现在发往通道 A 的内容里。

## 5. 路由与后端适配器

```text
route(req):
  if not authOK or quota exceeded -> REJECTED
  if category(req) == content      -> 通道 A
  else if adapterB.enabled         -> 通道 B
  else                              -> REJECTED/STUDENT_DATA
```

- 路由由网关配置决定，调用方无法选择或覆盖。
- 适配器统一接口：`complete(model, prompt, limits)`、`embed(model, texts)`；提供方、模型名、端点、密钥全部来自配置与环境变量，不写入代码或仓库（0076 第 5 条、0077 第 4 条）。
- 通道 A（Cloudflare Workers AI）通过其 REST 接口调用，使用账号 ID 与 API Token（环境变量注入）。不使用 Cloudflare 独有的存储（KV、D1）保存业务数据。
- 通道 B（私有化，vLLM 的 OpenAI 兼容接口）第一期只留适配器接口与配置项，`enabled=false`。迁到国内后也可新增国内模型适配器，作为通道 A 的替换。

## 6. 模型选型（第一期，通道 A）

选型依据：需覆盖中文与英文、成本低、可经 REST 调用；仅用于离线出题与文本生成，不要求实时低延迟。**模型名放配置，以下为默认值与备选，S-25-b 开工时对照 Cloudflare 当时的模型目录核对一次，不可用则取同级别替代并在 PR 中写明。**

| 用途 | 默认 | 备选 | 理由 |
| --- | --- | --- | --- |
| `complete`（出题、讲解文本） | `@cf/qwen/qwen3-30b-a3b-fp8` | `@cf/meta/llama-3.3-70b-instruct-fp8-fast` | 默认模型中文与学科文本能力较好，备选英文强 |
| `embed` | `@cf/baai/bge-m3` | `@cf/baai/bge-large-en-v1.5`（仅英语） | 多语言，中英混合检索可用 |

- 生成内容和其他内容一样，必须走审核泳道定稿后才能入库或上线（0076 第 2 条）；网关不直接写题库。
- 题目离线生产与在线调用分开配额（第 7 节）。

## 7. 限流与降级

- 按 `UserId` 与 `SubjectCode` 配额，数值后台配置；离线批处理（`item_gen` 等）使用独立配额。
- 通道 A 不可用或超时：返回 `DEGRADED`，不自动改走其他通道（尤其学生数据请求不得因故障被改路由到外部后端）。
- 学科游戏不得因模型故障或拒绝而阻塞；`REJECTED/STUDENT_DATA`、`DEGRADED`、`UNAVAILABLE` 由学科决定前端表现（预置提示、固定讲解）。

## 8. 日志与审计

- 审计只记：时间、学科、用途、类别、通道、模型名、耗时、token 数、结果状态、拒绝原因、涉及的**字段名**。
- 不记录字段值，不记录原始 prompt 与模型输出（0076 第 3 条）。
- 学生对话与学习行为不用于训练外部模型。

## 9. 与 WBS 后续行的接口

- S-25-b：实现通道适配器、路由、限流、审计；S-25-c/d 按本文件的接口与规则测试（拒绝用例必须覆盖第 4 节规则 1–5）。
- 上线条件：未成年人与个人信息条款，上线前须经法务复核（硬性规则 3；0059 不阻塞开发）；Cloudflare 账号与密钥按仓库现有密钥管理方式配置。

## 10. 服务间鉴权（#1 裁定，2026-11-22 14:59）

- **方式**：内网服务令牌。每个服务持有独立密钥，由部署环境注入，不写入代码或仓库。
- **可达范围**：服务只在内网可达，不提供公网入口。学生端只通过学科服务访问 AI 功能。
- **调用方身份**：只接受持有有效服务令牌的服务。令牌缺失、过期，或与请求中的 `subject` 不匹配，一律拒绝，并记录拒绝次数（不记录请求内容）。
- **学生端不直连网关**：学生的会话令牌由身份服务签发与校验，网关不接收学生端的原始令牌。
- **userId 的来源**：学科服务把已校验的 `userId` 放入请求，网关只用于配额与审计，不用于鉴权。
- **事件总线**：数据平台只通过事件总线（发件箱）通信，不发起 HTTP 调用，不适用本节的令牌校验。若数据平台需要通过 HTTP 调用网关或身份服务，同样使用内网服务令牌。
- **轮换**：密钥轮换由部署环境负责，本文档不规定周期。
