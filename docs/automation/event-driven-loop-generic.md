# 事件驱动的 AI 协作循环：通用搭建指南

> 适用于在 GitHub 仓库里用 GitHub Actions 与 Claude Code Action 驱动多个「角色/子任务」持续推进的场景。本文不含任何具体项目的 issue 号、PR 号或科目名，可直接复用。

## 一、核心思路

- **事件驱动，不用定时任务**。每次 PR 合并、科目任务被启动，就触发下一步；没有事件就不运行。
- **一个 workflow 处理所有子任务**。登记表决定哪些子任务开通，workflow 按事件判定本次该做什么。
- **工作与审核分开**。工作模式产出 PR；审核模式对 PR 做检查，通过即合并。
- **启动与停止都靠标签**。启动标签开工，停止标签（needs-decision）立即让循环停下。

## 二、目录结构

1. **登记表**（如 `docs/automation/subjects.json`）：每个子任务一条，包括 key、标签、对应 issue、分支前缀、`enabled`，以及可选的 `parallel`。开通子任务 = 把 `enabled` 改为 true，经 PR 合并。
2. **单一 workflow**（如 `.github/workflows/loop.yml`），触发器：
   - `workflow_dispatch`：手动启动，输入子任务 key。
   - `issues: labeled`：子任务的 issue 被加上启动标签即开工。
   - `pull_request: closed`（已合并）：推进下一步。
   - `pull_request: opened / reopened / synchronize`：审核模式。
3. **resolve 作业**：根据事件输出 `mode`（work / review / none）、子任务 key、issue、分支名与 `slots`。
4. **guard 步骤**：标签检查、停止标签、每日上限、接口错误时的续跑。
5. **work / review 步骤**：调用 Claude Code Action，提示词写明子任务、规划文档、分支与 PR 规则。
6. **并发组**：工作模式按「子任务 + 槽」分组；审核模式按 PR 分组。

## 三、并行槽（可选）

- 在 `resolve` 的 `jobs.resolve.outputs` 中**显式声明** `slots`。只写进 `GITHUB_OUTPUT` 而不声明，下游的 `fromJSON(needs.resolve.outputs.slots)` 会取到空值，matrix 作业不会被创建。这是最容易踩的坑。
- 用 `strategy.matrix.slot` 生成多个槽；并发组写成「子任务 + 槽」，各槽才能同时运行、互不取消。共用一个组会排队串行。
- 自派发与续跑必须带上 `inputs[slot]`，否则续跑会同时拉起多条链。
- 空转计数按槽命名（如 `loop-idle-slot-N`），避免多个槽同时读写同一个标记。
- 建议按子任务开关并行（登记表中的 `parallel`），先开一个观察，再逐个开启。
- 已知风险：读改写标记存在竞争；规划不及时更新时，多个槽可能认领同一条任务。

## 四、每日上限与计数

- 用接口的 `total_count` 统计当日（UTC）运行数，单次请求即可，比翻页统计稳定。
- 读数与启动之间没有锁，多槽时会超发，超发量约为槽数减一。上限要留余量。
- 注意时区：统计按 UTC 日，换算成本地时间要加偏移。
- 上限值放在 workflow 的环境变量里，便于随时调整。

## 五、守门与断链恢复

- 遇到接口错误（如 503）时，用 `resume_later`：等待一段时间后，以同一子任务、同一槽重新派发，然后本次运行停止。不要静默退出，否则链条断掉且无人察觉。
- 空转达到阈值（如连续 3 轮无可推进工作）后停止，避免空耗资源。不要用大阈值加退避，实践中会浪费大量运行次数。

## 六、审核

- 审核模式的并发组按 PR 分组。若与工作模式共用一组，新事件会取消还没跑完的审核。
- 审核时 PR 分支的 workflow 文件若与主分支不一致，会报 `workflow validation error` 而跳过。修复方法：对 PR 分支执行 `PUT repos/{owner}/{repo}/pulls/{n}/update-branch`，再重新审核。
- 每个交付任务都应有对应的审核任务，否则审核方只能按兜底口径审，结论容易变成「暂不合并」。
- 审核通过即合并，不要每次都等人工批准。合并前确认规划文件中该任务的状态已更新。

## 七、防止直推主分支

- 在工作步骤 checkout 后安装 pre-push 钩子，拒绝推送主分支（`refs/heads/main`、`refs/heads/master`），并设置 `core.hooksPath`。
- 只靠提示词约束不可靠。

## 八、权限与密钥

- 作业需要 `id-token: write`，否则 Claude Code Action 报 `Could not fetch an OIDC token`。
- 仓库 Secrets 二选一：
  - `ANTHROPIC_API_KEY`：按 API 用量计费。余额不足时报 `Credit balance is too low`，此时 key 本身有效。
  - `CLAUDE_CODE_OAUTH_TOKEN`：使用订阅套餐额度，在本机运行 `claude setup-token` 生成，参数名 `claude_code_oauth_token`。
- 订阅套餐与 API 计费是分开的，控制台里的促销抵扣金不等于套餐额度。
- 令牌必须整行复制，不能带换行或空格，否则报 `401 OAuth access token is invalid`。
- 不要把密钥粘贴进对话或文件。泄露的密钥要立即撤销。

## 九、排查方法

- 日志中 `total_cost_usd: 0` 且 `modelUsage: {}`，说明请求没有进入模型。此时看结果中的 `api_error_status` 与 `result` 字段定位原因。
- 默认输出是隐藏的，需要时加 `show_full_output: "true"` 与 `--verbose` 查看完整结果，排查完撤掉。
- 用一个小步骤直接调用 API（只输出 HTTP 状态码与错误类型，不输出密钥），可以区分「密钥无效」与「动作内部失败」。

## 十、常见踩坑

- **GraphQL 在部分自动化会话中不可用**：`gh pr create`、`gh pr merge`、`gh issue` 等命令可能报 403。改用 REST：`gh api repos/{o}/{r}/pulls -f head=... -f base=...`；合并用 `PUT repos/{o}/{r}/pulls/{n}/merge`。
- **`workflow_dispatch` 只在默认分支的 workflow 上生效**：改了 workflow 必须先合并到主分支。
- **jq 陷阱**：`$ref | startswith(.branch_prefix)` 中的 `.` 作用在字符串上，会报 `Cannot index string with string`。应写成 `.branch_prefix as $p | $ref | startswith($p)`。
- **PR 事件也会计入每日上限**：即使运行失败也计入。上限要留余量，或只统计进入模型的运行。
- **合并返回 405「Base branch was modified」**：rebase 到最新主分支后用 `--force-with-lease` 推送，再合并。
- **API 删除远端分支可能被拒绝**：需要在网页上手动删除。
- **Windows 本机**：PowerShell 的 `curl` 是别名，用 `curl.exe`；JSON 写文件时用无 BOM 的编码再 `--data-binary "@body.json"`；原生安装的 CLI 可能不在 PATH 中，用完整路径调用。

## 十一、启动与验证流程

1. 先通过 PR 把 workflow 与登记表合并到主分支。
2. 配置 Secrets 与仓库变量（如总开关）。
3. 手动 `workflow_dispatch`，指定子任务，确认：
   - 判定步骤输出正确的 mode 与 issue；
   - Claude 步骤的结果中 `is_error: false`，`total_cost_usd > 0`；
   - 产出了 issue 或 PR，并在目标 issue 留言。
4. 确认无误后，给子任务的 issue 加启动标签，循环开始推进。
5. 停止：给子任务的 issue 加停止标签（needs-decision）。
6. 遇到需要人工决定的事项，由决策者在对应 issue 中留下结论并移除停止标签，循环会继续。
