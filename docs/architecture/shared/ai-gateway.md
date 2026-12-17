# 共享 AI 网关 ai-gateway（接口定义 v0.3，S-25-a）

> 负责：共通对话（#23，泳道 issue #2232）。状态：设计稿，交审核泳道定稿后开发（S-25-b 起）。
> 依据：决定 0076（第一期接 Cloudflare Workers AI，只处理不含学生数据的请求）、0075、0026、0017。
> 修订要点（相对 v0.2）：新增“第一期云端后端”通道，仅限不含学生数据的离线场景；学生数据请求一律拒绝或路由私有化接口；私有化后端第一期只留接口。

## 1. 目标

- 所有学科通过同一入口调用大模型，统一鉴权、限流、审计、降级（report-v3 第 3 节：业务服务不直接调用模型）。
- **学生数据只由私有化部署的模型处理**（项目说明，report-v3 D6）。
- 路由由网关按请求内容判定，调用方不能选择或覆盖后端。

## 2. 分层与后端

```text
学科服务 ──> AI 网关 ──> [通道 cloud]   Cloudflare Workers AI（第一期，仅无学生数据）
                 │  └──> [通道 private] 私有化模型（vLLM，第一期只留接口，返回 NOT_AVAILABLE）
                 ├── 服务令牌鉴权（第 9 节）与配额
                 ├── 学生数据判定（第 4 节）：命中则拒绝或走 private
                 ├── RAG（按学科隔离的索引）
                 └── 审计（只记字段名与元数据，不记字段值）与降级
```

- `cloud` 通道只服务**离线批处理**用途（第 3 节 purpose 白名单）。
- `private` 通道是接口占位：第一期不部署，调用时返回 `NOT_AVAILABLE`；以后接入不改调用方。

## 3. 接口

```text
AI.complete(request) -> CompletionResult
AI.embed(subject, purpose, texts[]) -> Vector[]
AI.retrieve(subject, query, filter) -> Chunk[]
AI.reportFeedback(callId, rating, reason?) -> void      // 不含个人信息
```

```text
CompletionRequest {
  subject: SubjectCode            // 必填，用于隔离与审计
  purpose: Purpose                // 用途编码，见下表
  userId?: UserId                 // 仅用于配额与审计；出现即视为学生相关请求（第 4 节）
  inputs: { systemPrompt, messages[], variables? }   // variables 的键名纳入第 4 节扫描
  limits: { maxTokens, timeoutMs }
}
CompletionResult {
  callId: string                  // 用于 reportFeedback，不含个人信息
  status: OK | DEGRADED | REJECTED | NOT_AVAILABLE | RATE_LIMITED
  route: cloud | private          // 实际走的通道
  text?: string
  usage?: { inputTokens, outputTokens }
  rejectReason?: ForbiddenField[] | PurposeNotAllowed   // 只列字段名，不含值
}
```

用途（purpose）白名单：

| purpose | 说明 | 允许通道 |
| --- | --- | --- |
| item_gen | 离线出题（题库生产，产物走审核泳道） | cloud |
| asset_text | 素材文本、讲解文本生成（S-41 管线） | cloud |
| embed_content | 对题库/教材内容做向量化（RAG 建索引） | cloud |
| hint、explain | 面向学生的在线提示与讲解（会带作答上下文） | 仅 private（第一期 NOT_AVAILABLE） |
| feedback_summary | 学生反馈归纳 | 仅 private |

- 不在白名单的 purpose：`REJECTED(PurposeNotAllowed)`。
- 第一期没有自由对话接口（第 8 节）。
- `AI.retrieve` 只检索学科内容索引（教材/题库内容，不含学生数据）；索引由 `embed_content` 建立。
- 错误码与降级：`DEGRADED` 表示后端不可用或超时，调用方用预置内容；游戏不得因此阻塞。

## 4. 学生数据判定与拒绝/私有化路由规则

判定在网关内部执行，三道，**任一命中即视为含学生数据**：

1. **字段名扫描**：请求结构（含 `variables` 键名、结构化 payload 字段名）命中禁止字段名清单：`userId`（作为内容字段）、`studentName`、`realName`、`school`、`class`、`grade`（与个人关联时）、`phone`、`email`、`address`、`guardian*`、`parent*`、`answer`、`answers`、`attempt*`、`score`（个人成绩）、`progress`、`mistake*`、`deviceId`。清单放在 `packages/shared` 配置中，由 S-25-b 实现，可后台增补。
2. **用途判定**：purpose 属于 `hint`、`explain`、`feedback_summary` 一律视为学生相关。
3. **文本模式扫描**：文本中出现手机号、邮箱、身份证号、18 位以上数字串等明显个人信息格式。此道为兜底，不替代前两道，也不能证明“不含学生数据”。

路由结果：

| 判定 | purpose 允许 cloud | 结果 |
| --- | --- | --- |
| 未命中 | 是 | route=cloud，调用 Workers AI |
| 命中 | 任意 | 不得走 cloud。有 private 通道且 purpose 允许：route=private；否则 `REJECTED`（第一期 private 为 NOT_AVAILABLE） |
| 请求带 `userId` 且 purpose 为离线用途 | 是 | 视为误用：`REJECTED(ForbiddenField=userId)` |

- 拒绝时只记录一次校验失败，审计里只记字段名（如 `answers`），**不记字段值**，不记原始输入输出。
- 默认拒绝：判定过程出错或无法判断时按“命中”处理。
- 离线调用方（出题、素材管线）只传学科内容与题目模型字段，不得夹带用户数据；调用方自测须覆盖此点。

## 5. 数据、日志与密钥

- 日志只记元数据：学科、用途、通道、耗时、token 数、结果状态、命中的字段名。
- Cloudflare 账号 ID 与 API Token 通过部署环境注入（与现有密钥管理方式一致），不写入代码、文档或日志；每个调用服务使用独立服务令牌（第 9 节）。
- 发往 Cloudflare 的内容只有内容生产类文本；生成结果入库前走审核泳道，不直接上线。
- 不用任何请求内容训练外部模型（report-v3 第 6 节）。

## 6. 限流与降级

- 按 `SubjectCode` 与 purpose 配额，离线批处理与在线调用分开计量；数值后台配置。
- 超限返回 `RATE_LIMITED`；后端不可用返回 `DEGRADED`；离线任务由调用方退避重试。

## 7. 第一期模型选型（0076 第 4 条）

| 用途 | 首选 | 备选 | 理由 |
| --- | --- | --- | --- |
| 文本生成（item_gen、asset_text） | Workers AI 上的 Qwen 系列指令模型（中英双语较好，覆盖语文与英语内容） | Llama 系列指令模型 | 五科内容以中文为主，英语科需英文能力 |
| 向量（embed_content） | `@cf/baai/bge-m3`（多语言） | 目录中其他多语言 embedding 模型 | 中英混合内容检索 |

- 具体型号以 S-25-b 实现时 Cloudflare 模型目录与配额为准，通过网关配置项指定（不进代码常量），变更在 PR 中写一句即可（小事）。
- 选型验收：用各科各抽 20 条已审核题目的题干做离线生成对照，由学科审核泳道抽检，不合格则换备选。
- 内容通道可配两家后端（0076 第 9 条）：`CF_*` 为 Cloudflare，`AI_COMPAT_*` 为 OpenAI 兼容服务（现为 jidoraku03 私有 AI 库）；`AI_GATEWAY_PRIMARY` 选主后端，文本失败自动切换，向量不切换。改主后端后须重建内容索引。私有库冷启动约 1 分钟，各科用 GatewayClient 生成文本时超时应设到 5 分钟以上。
- 私有化模型型号与部署位置仍待真人指定（report-v3 风险表），不阻塞第一期。

## 8. 未成年人与 AI 内容策略（大事，真人确认）

- 自由对话接口草案中不实现，等待真人确认 AI 内容策略。
- 未成年人的使用时长与消费限制，待法务复核后接入配额。

## 9. 服务间鉴权（#1 裁定，2026-11-22 14:59）

- **方式**：内网服务令牌。每个服务持有独立密钥，由部署环境注入，不写入代码或仓库。
- **可达范围**：服务只在内网可达，不提供公网入口。学生端只通过学科服务访问 AI 功能。
- **调用方身份**：只接受持有有效服务令牌的服务。令牌缺失、过期，或与请求中的 `subject` 不匹配，一律拒绝，并记录拒绝次数（不记录请求内容）。
- **学生端不直连网关**：学生的会话令牌由身份服务签发与校验，网关不接收学生端的原始令牌。
- **userId 的来源**：学科服务把已校验的 `userId` 放入请求，网关只用于配额与审计，不用于鉴权。
- **事件总线**：数据平台只通过事件总线（发件箱）通信，不发起 HTTP 调用，不适用本节的令牌校验。若数据平台需要通过 HTTP 调用网关或身份服务，同样使用内网服务令牌。
- **轮换**：密钥轮换由部署环境负责，本文档不规定周期。
