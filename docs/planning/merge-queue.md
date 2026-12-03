# 合并队列快照（2026-12-03）

- 生成者：项目总监（合并队列支线）｜关联：#68、0018
- 基线：origin/main `369206d`
- 范围：全部开放 PR，共 29 个（快照时刻，按 #number 排序）
- 依据：0018 第一节（合并条件）与第二节（证据包三行：`head: <sha>`、`命令:`、`结果:`，附完整测试输出，sha 与当前 head 一致）
- 本文件只记录判断，不合并、不关闭任何 PR。合并与关闭由总监在 #68 确认后执行。

## 判定标准

同时满足才列为「可合并」：
1. PR 描述写明 head sha，且与当前 head 前缀一致；
2. 「命令」「结果」两行齐全，并附 analyze / test 完整输出；
3. 测试证据通过；数据库相关测试以 CI MySQL 工作流为准（0018 第二节）。

纯文档 PR 没有 analyze / test。按 0018 文字仍须写三行，因此无三行的文档 PR 记为「缺证据」；三行齐全但「不适用」的，单列为「需总监裁定」。

## 汇总

| 判定 | 数量 | PR |
|---|---|---|
| 可合并 | 4 | #320、#321、#322、#323 |
| 需总监裁定 | 1 | #314 |
| 建议关闭（与 main 无差异） | 1 | #290 |
| 与其他 PR 重复 | 1 | #318（与 #324 修改同一文件） |
| 缺证据 | 22 | 见第三、四节 |
| 有冲突（GitHub 当前报告 mergeable=clean） | 0 | — |

## 一、可合并（4）

| PR | 分支 | head | 内容 | 证据 | 备注 |
|---|---|---|---|---|---|
| #320 | feat/english-analytics-events-7 | b2fe01b | 英语埋点模型与本地队列（#7） | 三行齐；analyze、test 完整输出 | — |
| #321 | feat/english-daily-plan-7 | 981496c | 英语每日学习计划（#7） | 三行齐；analyze、test 完整输出 | — |
| #322 | feat/shared-parent-login-23 | 3dcae68 | 共通家长登录凭证（0019，#23） | 三行齐；窄范围 mvn 完整输出（21 项通过） | 本地完整套件基线即失败（无 MySQL），按 0018 以 CI MySQL 结果为准；合并前建议附 CI 链接 |
| #323 | feat/english-acceptance-data-entry-7 | d7f5bdb | 英语单元验收入口按数据读取（#7） | 三行齐（写作「分支名 + 短 sha」，sha 对应）；analyze、test 完整输出 | 格式与模板略有出入，不影响判定 |

## 二、需总监裁定（1）

- #314 `feat/shared-question-model-23`（5067e08）：0022 题目模型契约草案，纯文档。三行齐全，但「命令」「结果」写「不适用」。请总监裁定文档 PR 是否豁免 analyze / test。

## 三、建议关闭（1）

- #290 `feat/physics-issue-5-ch02-sound-use`（b283621）：相对 main 无文件差异（changed_files=0）。请总监确认后关闭，本快照不关闭。

## 四、与其他 PR 重复（1）

- #318 `docs/merge-queue`（465c5e6）：与 #324 修改同一文件 `docs/planning/merge-queue.md`。本次快照已合并进 #324 的分支，建议关闭 #318。

## 五、缺证据（22）

### 代码 PR：有完整输出，但缺「head / 命令 / 结果」三行，sha 无法对应（10）

| PR | 分支 | head | 补充说明 |
|---|---|---|---|
| #286 | feat/physics-issue-5-f12-stacked | bd9e5d5 | 改 physics `entry.dart` |
| #296 | feat/physics-issue-5-ch03-temperature | 9fd5074 | 改 physics `entry.dart` |
| #298 | feat/physics-issue-5-ch05-lens-concept | 7a222df | 改 physics `entry.dart` |
| #303 | feat/physics-issue-5-ch06-mass-density | b2dc48d | 改 physics `entry.dart` |
| #306 | feat/physics-issue-5-data-loader | 191123c | 改 physics `entry.dart`、`levels.json`、选择题关卡加载层 |
| #299 | feat/chemistry-issue-6-unit2-level1-6q | 33f0547 | — |
| #300 | feat/chemistry-issue-6-guide-safety | 8320780 | 改 `quiz_page.dart` |
| #301 | feat/chemistry-issue-6-unit1-match | e1dd0b9 | 与 #304 同改 chemistry `README.md`、`entry.dart` |
| #304 | feat/chemistry-issue-6-drop-level2 | f1abd02 | 与 #301 同改 chemistry `README.md`、`entry.dart` |
| #302 | feat/math-mastery-rules-f6 | f856cc5 | 见下方补充 |

补充（#302）：
- 无三行；PR 正文的验证段写明「本机未能用 `MasteryRuleLoader` 实际加载」，改用 Node 替代，不是 0018 要求的 analyze / test 输出。
- 改动在 `services/data-platform/`，不属于数学负责范围。#92 的裁定允许学科以 PR 提交规则文件，但需数据平台审核格式。
- 上一版快照把它列为「可合并」，本版据此改为缺证据。

### 文档 PR：无三行（12）

| PR | 分支 | head | 说明 |
|---|---|---|---|
| #259 | design/math-unit02-guide | 8357a67 | 数学第 2 岛向导草稿（#3） |
| #289 | feat/chemistry-issue-6-unit3-design | cf4908d | 化学第三单元设计草案（#6） |
| #307 | docs/wbs-english | 3ec3ba7 | 英语 WBS（#2） |
| #309 | docs/wbs-math | e91d710 | 数学 WBS（#3） |
| #310 | docs/wbs-chinese | 5b49f8f | 语文 WBS（#4） |
| #311 | docs/wbs-physics | 52e714f | 物理 WBS（#5） |
| #312 | docs/wbs-shared | 2b2be10 | 共通与数据平台 WBS（#23、#92） |
| #313 | docs/wbs-chemistry | 9e52e84 | 化学 WBS（#6） |
| #316 | docs/finalize-queue | 57bdbbe | 定稿待审清单（#68） |
| #317 | docs/inventory-verified | 7d336e7 | 游戏功能盘点核对表（#68） |
| #319 | docs/design-prereview | 0c8fd1e | 设计稿四维度预审意见（#68） |
| #324 | docs/merge-queue-2026-12-03 | 5379890 | 本快照所在 PR，本次更新后应补三行（命令：无；结果：不适用）|

说明：纯文档 PR 是否统一豁免三行，请总监裁定。若豁免，这 12 个可转为「不适用」。

## 六、冲突与重叠风险

- GitHub 报告全部 PR 相对 main 为 `mergeable=clean`，当前无冲突。
- 同改文件（合并顺序需注意，合并后其余 PR 可能需要 rebase）：
  - physics `apps/physics/lib/entry.dart`：#286、#296、#298、#303、#306；
  - chemistry `apps/chemistry/README.md`、`entry.dart`：#301、#304。
- 英语 #320、#321、#323 未逐一核对文件重叠。
