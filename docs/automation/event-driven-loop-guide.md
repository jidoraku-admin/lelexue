# 事件驱动循环：搭建步骤与踩坑（可复用）

> 来源：issue #456。本文件是复用版指南，issue 中是完整记录。

## 一、最终结构（可直接复用）

1. **科目登记表** `docs/automation/subjects.json`：每科一条（key、label、issue、branch_prefix、enabled）。开通一个科目 = 把 enabled 改为 true，经 PR 合并。
2. **单一 workflow**（如 `subject-role-loop.yml`），触发器：
   - `workflow_dispatch`（输入 subject，手动启动）
   - `issues: labeled`（科目 issue 加 `lanes-approved` 即开工，这是启动开关）
   - `pull_request: closed`（合并后推进下一步）
   - `pull_request: opened/reopened/synchronize`（审核模式）
3. **resolve 步骤**：按事件决定 mode（work / review / none）、科目、issue、分支名。分支名用 branch_prefix 匹配科目。
4. **guard 步骤**：
   - 没有 `lanes-approved` 退出；
   - 有 `needs-decision` 退出（人工/总监停止开关）；
   - 每日运行上限（统计当日 workflow runs 数）。
5. **work / review 两个步骤**：使用 `anthropics/claude-code-action@v1`，prompt 写明科目、WBS、决定记录、分支与 PR 规则。
6. **concurrency** 按科目分组，避免同一科目并发。

## 二、权限与密钥

- workflow 需要 `id-token: write`（claude-code-action 通过 OIDC 换取应用 token），否则报 “Could not fetch an OIDC token”。
- 仓库 Secrets 配置其一：
  - `ANTHROPIC_API_KEY`（API 按量计费，账户余额不足会报 `Credit balance is too low`，此时 key 本身有效）；
  - `CLAUDE_CODE_OAUTH_TOKEN`（用 Max 套餐额度，参数 `claude_code_oauth_token`；在本机运行 `claude setup-token` 生成）。
- Max 套餐与 API 计费分开，Console 里的 “API credit (Max)” 只是促销抵扣金，不等于 Max 套餐可用于 API key。
- 令牌必须整行复制，不能带换行或空格，否则报 `401 OAuth access token is invalid`。

## 三、排查方法（关键）

- 日志里 `total_cost_usd: 0` 且 `modelUsage: {}`，说明请求没有进入模型。此时看 result 里的 `api_error_status`、`result` 字段才能定位（如 `Credit balance is too low`、`OAuth access token is invalid`）。
- 默认输出被隐藏，加 `show_full_output: "true"` 与 `--verbose`（claude_args）可看到完整结果。排查完撤掉。
- 用一个小步骤在 runner 上直接 curl API（只输出 HTTP 状态码与错误类型，不输出 key），可区分 “key 无效” 与 “action 内部失败”。

## 四、踩坑清单

- **GitHub GraphQL 在 Claude Code 会话中不可用**：`gh pr create`、`gh pr merge`、`gh issue` 部分命令会报 403。改用 REST：`gh api repos/{o}/{r}/pulls -f head=... -f base=...`；合并用 `PUT repos/{o}/{r}/pulls/{n}/merge`。
- **workflow_dispatch 只能在默认分支上的 workflow 上触发**：改了 workflow 必须先合并到 main。
- **jq 陷阱**：`$ref | startswith(.branch_prefix)` 中的 `.` 作用在字符串上，会报 `Cannot index string with string`。写成 `.branch_prefix as $p | $ref | startswith($p)`。
- **PR 事件也会触发运行**：即使运行失败，也计入每日上限。上限应只统计真正进入模型的运行，或上限要留足余量。
- **合并 405 “Base branch was modified”**：rebase 到最新 main 后 `--force-with-lease` 推送再合并。
- **API 删除远端分支会 403**：需在 GitHub 网页上手动删除。
- **Windows 本机**：
  - PowerShell 的 `curl` 是 Invoke-WebRequest 的别名，用 `curl.exe`；
  - JSON 放文件里用 `WriteAllText`（无 BOM）再 `--data-binary "@body.json"`；
  - Claude Code 原生安装到 `%USERPROFILE%\.local\bin`，默认不在 PATH 中，需用完整路径或改 PATH。
- **密钥不进聊天**：排查时不要把 key 或 token 粘贴到对话中；泄露的 key 要立即在 Console 撤销。

## 五、启动与验证流程（下次照做）

1. 在 main 上合并 workflow 与登记表（先 PR，后合并）。
2. 配置 Secrets 与仓库变量（如 `SHARED_LOOP_ENABLED`）。
3. 手动 `workflow_dispatch`，subject=该科目，确认：
   - 判定步骤输出正确的 mode 与 issue；
   - claude 步骤的 result 中 `is_error: false`，`total_cost_usd > 0`；
   - 产出 issue 与 PR，并在目标 issue 留言。
4. 确认无误后，给科目 issue 加 `lanes-approved`，循环按 WBS 逐条推进。
5. 停止方式：给科目 issue 加 `needs-decision`。

## 六、2026-12-05 补充：已验证的经验（新增）

本节补充 #456 之后的实践。前面的结构仍然有效，以下是新增或修正的部分。

### 1. 并行槽（一科两个并行工作轮）
- 用 `strategy.matrix.slot` 做两槽，但 **resolve 必须在 `jobs.resolve.outputs` 中显式声明 `slots`**。只写进 `GITHUB_OUTPUT` 而不声明，matrix 的 `fromJSON(needs...)` 取到空值，loop 作业根本不会被创建（我们因此踩过一次，见 #579、#581、#710）。
- 并发组按「科目 + 槽」分组（`subject-loop-{科目}-{槽}`），两槽才能同时运行、互不取消。共用一个组会排队串行。
- 自派发与守门续跑必须带上 `inputs[slot]`，否则续跑会同时拉起两条链。
- 空转计数按槽命名（`loop-idle-slot-N`），避免两槽读写同一标记。
- 并行是按科目开关的（`subjects.json` 中的 `parallel`），先开一科观察，再逐科开启。

### 2. 每日上限与计数
- 用 `total_count` 统计当日（UTC）全部运行数，单次请求即可，比翻页统计稳定。
- 读数与启动之间没有锁，多槽时可能超发，超发上限约为槽数减一。上限值要留余量。
- 注意时区：统计是 UTC 日，换算成东京时间要加 9 小时。

### 3. 守门与断链恢复
- 守门遇到接口错误（如 503）要 `resume_later`：等待后同科目、同槽重新派发，然后停止本次运行。不要静默退出，否则链条断掉而无人察觉。
- 续跑只在空转达到阈值后停止（阈值 3 轮，不做退避；曾试过 12 轮，资源浪费，已取消）。

### 4. 审核并发
- 审核模式的并发组要按 PR 分组（`subject-review-{PR号}`）。若与工作模式共用一组，新的事件会取消还没跑完的审核。

### 5. 禁止直推 main
- 工作轮 checkout 后安装 pre-push 钩子，拒绝推送 `refs/heads/main` 与 `master`，并设置 `core.hooksPath`。只靠提示词约束不可靠，我们因此发生过两次直推（已撤回）。

### 6. 审核与合并的具体约定
- 审核 PR 的 workflow 文件与 main 不一致时，会报 `workflow validation error` 而跳过。修复方法：对 PR 分支执行 `PUT repos/{o}/{r}/pulls/{n}/update-branch`。
- 审核泳道必须在 WBS 中存在，否则审核方只能按兜底口径，结论会变成「暂不合并」。每个交付泳道都要配一条审核泳道。
- 总监审核通过即合并（见 #702 对应的 CLAUDE.md 规则）。合并前确认 PR 对应的 WBS 行状态已更新（见 #698）。

### 7. 每次改 workflow 都要注意
- `workflow_dispatch` 只在默认分支上的 workflow 生效，改动要先合并到 main 才能验证。
- 改动后用探针分支做隔离测试，测试完毕删除远端分支。
- 连续失败 3 次即停，给对应 issue 打 `needs-decision`，附错误日志。

### 8. 已知风险（尚未解决）
- 空转标记是读改写 issue 正文，并行时两槽同时写回会互相覆盖。
- WBS 未及时更新时，两槽可能认领同一泳道，建出重复 issue。
- 每日上限有超发窗口。
