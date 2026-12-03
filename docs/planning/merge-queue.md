【项目总监｜全项目｜#68】

# 合并队列快照（2026-12-03）

- 状态：快照，待总监审核。本文件只记录判断，不合并、不关闭任何 PR。合并由总监在 #68 确认后执行（0018 规定的当场合并，由总监按本表执行）。
- 基线：origin/main = `954e307`（0028）。
- 范围：全部 37 个开放 PR（GitHub API 列表），逐个核对 head sha、三行证据包（`head:` / `命令:` / `结果:`，0018 第二节）、完整测试输出、与 main 的冲突、与其他 PR 的文件重叠。
- 冲突判断：GitHub 的 `mergeable` 全部为 null（未计算），仅 #335、#336 显示 dirty。其余由本地 `git merge-tree` 对照 origin/main 核验，结果见第二节。
- 结论分类：可合并 / 缺证据 / 有冲突 / 重复（另记：无实际改动、待裁定）。

## 一、汇总

| 结论 | 数量 | PR |
|---|---|---|
| 可合并 | 5 | #302、#320、#321、#323、#327 |
| 缺证据 | 23 | #322、#306、#304、#303、#301、#300、#299、#298、#296、#290、#286、#325、#319、#317、#316、#313、#312、#311、#310、#309、#307、#289、#259 |
| 有冲突 | 2 | #335、#336 |
| 重复 | 6 | #318、#324、#326、#328、#330、#331（均为合并队列快照，同改 `docs/planning/merge-queue.md`） |
| 待总监裁定 | 1 | #314（文档 PR，三行齐，但「命令」为「无」） |

合计 37 个。

## 二、逐个判断

### 2.1 可合并（sha 对应、三行齐、完整输出、与 main 无冲突）

| PR | 分支 | 标题 | 说明 |
|---|---|---|---|
| #302 | feat/math-mastery-rules-f6 | 掌握规则文件 mastery-rules/math.json（F6） | sha `f856cc5` 对应；Maven 测试 28 项通过，并用 MasteryRuleLoader 实际加载通过。文件位于 `services/data-platform/`，依 #92 应由数据平台审核格式，合并前需确认数据平台已审。 |
| #320 | feat/english-analytics-events-7 | 埋点事件模型与本地待发布队列（#7） | sha `b2fe01b` 对应；analyze 无问题，test 144 项全部通过。与 #323 同改 `apps/english/lib/ui/acceptance_page.dart`（见第三节）。 |
| #321 | feat/english-daily-plan-7 | 每日学习计划（#7） | sha `981496c` 对应；analyze 无问题，test 148 项全部通过。仅改 `apps/english`。 |
| #323 | feat/english-acceptance-data-entry-7 | 单元验收入口改为按数据读取（#7） | sha `d7f5bdb` 对应（写在「head:」行括号内）；analyze 无问题，test 140 项全部通过。与 #320 重叠（见第三节）。 |
| #327 | feat/chemistry-issue-6-unit1-data | 第一单元题目数据化（0024，#6） | sha `c7992bb` 对应；analyze 无问题，test 81 项全部通过。与 #301、#304 同改 `apps/chemistry/lib/entry.dart`，正文要求先合 #301；#301 缺证据，合并前需先解决顺序。 |

### 2.2 缺证据

| PR | 分支 | 缺什么 |
|---|---|---|
| #322 | feat/shared-parent-login-23 | sha 对应，但测试只跑了窄范围（4 个相关测试，BUILD SUCCESS）；「命令」写「全量」，说明又写「窄范围」，前后矛盾。其余 IdentityServiceTest / IdentityApiTest 在本地为基线失败。需附 CI MySQL 工作流链接或补全量输出（0018 第二节）。 |
| #306 | feat/physics-issue-5-data-loader | 正文无 `head:` / `命令:` / `结果:` 三行。与 #286、#296、#298、#303 同改 `apps/physics/lib/entry.dart`。 |
| #304 | feat/chemistry-issue-6-drop-level2 | 正文无三行。与 #301、#327 同改 `entry.dart`。 |
| #303 | feat/physics-issue-5-ch06-mass-density | 正文无三行。与 #286、#296、#298、#306 同改 `entry.dart`。 |
| #301 | feat/chemistry-issue-6-unit1-match | 正文无三行。与 #304、#327 同改 `entry.dart`、`pubspec.yaml`、`README.md`。是 #327 的合并前置。 |
| #300 | feat/chemistry-issue-6-guide-safety | 正文无三行。 |
| #299 | feat/chemistry-issue-6-unit2-level1-6q | 正文无三行。 |
| #298 | feat/physics-issue-5-ch05-lens-concept | 正文无三行。与其他物理 PR 同改 `entry.dart`。 |
| #296 | feat/physics-issue-5-ch03-temperature | 正文无三行。与其他物理 PR 同改 `entry.dart`。 |
| #290 | feat/physics-issue-5-ch02-sound-use | 无实际改动（与 main 的文件差异为 0），正文自述「撤回后相对 main 无实际改动，建议关闭」。另正文无三行。建议关闭，由总监决定。 |
| #286 | feat/physics-issue-5-f12-stacked | 正文无三行。与其他物理 PR 同改 `entry.dart`。 |
| #259 | design/math-unit02-guide | 设计草案，sha 对应，但无「命令」「结果」行。待总监定稿，不属于合并范围。 |
| #325 | docs/planning-schedule-draft | 文档 PR，无三行。 |
| #319 | docs/design-prereview | 文档 PR，无三行。 |
| #317 | docs/inventory-verified | 文档 PR，无三行。 |
| #316 | docs/finalize-queue | 文档 PR，无三行。 |
| #313 | docs/wbs-chemistry | 文档 PR，无三行。 |
| #312 | docs/wbs-shared | 文档 PR，无三行。 |
| #311 | docs/wbs-physics | 文档 PR，无三行。 |
| #310 | docs/wbs-chinese | 文档 PR，无三行。 |
| #309 | docs/wbs-math | 文档 PR。正文含多次「head:」修订行（e91d710、ff8dc7b、2afe98c），顶部 `2afe98c` 与当前 head 一致；但修订行混杂，不符合三行格式。无测试输出。 |
| #307 | docs/wbs-english | 文档 PR，无三行。 |
| #289 | feat/chemistry-issue-6-unit3-design | 设计草案（v0.19），无三行。 |

说明：文档 PR 不涉及测试。0018 第二节的三行格式面向代码 PR，文档 PR 的「命令」「结果」可写「不适用」，是否豁免由总监裁定（见第四节）。

### 2.3 有冲突

| PR | 分支 | 说明 |
|---|---|---|
| #335 | docs/decision-0029-director-rulings | 与 main 冲突（mergeable=false，dirty）。与 #336 同改 `docs/decisions/README.md`。正文无三行。 |
| #336 | docs/decision-0030-open-items | 与 main 冲突（mergeable=false，dirty）。与 #335 同改 `docs/decisions/README.md`。正文无三行。 |

### 2.4 重复（合并队列快照）

以下 6 个 PR 均为「合并队列快照」，都只改 `docs/planning/merge-queue.md`，互相重复：

- #318（分支 `docs/merge-queue`）
- #324（分支 `docs/merge-queue-2026-12-03`）
- #326（分支 `docs/merge-queue-snapshot-2026-12-03`）
- #328（分支 `docs/merge-queue-live-2026-12-03`）
- #330（分支 `docs/merge-queue-2026-12-03-director`）
- #331（分支 `docs/merge-queue-2026-12-03-scheduled`）

建议保留一个，其余由总监关闭。本快照 PR 也是同类，见第五节。

### 2.5 待总监裁定

- #314（分支 `feat/shared-question-model-23`）：0022 题目模型与校验契约草案 v0.1。三行齐，sha `5067e08` 对应，「命令」写「无」、「结果」写「不适用」。文档草案，待 stage:design-final 定稿，不宜当作可合并代码。是否需要定稿后才合并，由总监决定。

## 三、文件重叠与合并顺序

- `apps/physics/lib/entry.dart`：#286、#290、#296、#298、#303、#306 共改。与 main 均无冲突，但先合并者会让后者产生冲突，需按顺序处理或逐个重基。
- `apps/chemistry/lib/entry.dart`：#301、#304、#327 共改。#327 正文要求先合 #301。
- `apps/english/lib/ui/acceptance_page.dart`：#320 与 #323 共改，合并后另一个需重基。
- `docs/decisions/README.md`：#335、#336 共改，二者都有冲突。
- `docs/planning/merge-queue.md`：六个快照 PR 共改，见 2.4。

## 四、需要总监定的事

1. 文档 PR 是否按 0018 豁免三行与测试输出（影响 #307–#325 等 13 个文档 PR 的结论）。
2. #290 是否关闭（作者已自述无实际改动）。
3. 六个合并队列快照 PR 只保留一个，其余关闭。
4. #302 是否已由数据平台按 #92 完成格式审核。
5. #322 需补 CI MySQL 工作流链接，或补全量输出。
6. #335 与 #336 需先解决与 main 的冲突。
7. 0018 第一节规定符合条件的 PR 由总监提交后当场合并；本快照要求合并统一在 #68 确认后执行，二者在时序上有出入，请总监统一口径。

## 五、本快照

- 本文件由定时任务生成，每次运行覆盖本文件。
- 同类快照 PR 已有六个（见 2.4），本次再开一个，请总监在审核时一并处理。
- 本次分支名为 `docs/merge-queue-2026-12-03-queue-run`，不使用 `docs/merge-queue`：该分支已被 #318 占用，直接推送会改动其内容。
