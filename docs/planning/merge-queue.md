# 合并队列快照（#68）

- 依据：docs/decisions/0018-flow-speed-2026-12-02.md 第一、二节（合并条件）
- 基线：origin/main 369206d（2026-12-03）
- 范围：全部 32 个开放 PR
- 性质：只读快照。未合并、未关闭任何 PR。合并由总监在 #68 确认后执行。

## 判定标准（0018）

1. PR 描述含 `head: <sha>`，且与当前 head 一致；
2. PR 描述含 `命令:` 与 `结果:` 两行；
3. 附完整测试输出（analyze / test 结果行），与 head sha 对应；
4. 与 main 及其他 PR 无文件级冲突。

四类建议：可合并 / 缺证据 / 有冲突 / 与其他 PR 重复。

## 一、可合并（5）

| PR | 分支 | head | 证据 | 备注 |
|---|---|---|---|---|
| #302 | feat/math-mastery-rules-f6 | f856cc5 | 三行齐全；mvn 测试与 MasteryRuleLoader 实际加载输出；CI「mvn test（MySQL 8.0）」success | 改动在 services/data-platform，依据 #92 裁定 |
| #320 | feat/english-analytics-events-7 | b2fe01b | 三行齐全；analyze No issues；test All tests passed（144 项） | 与 #323 冲突，建议先合本 PR |
| #321 | feat/english-daily-plan-7 | 981496c | 三行齐全；analyze No issues；test All tests passed（148 项） | 与其他 PR 无冲突 |
| #322 | feat/shared-parent-login-23 | 3dcae68 | 三行齐全；窄范围 mvn 测试 21 项 BUILD SUCCESS，完整输出在正文 | 数据库完整套件未在 CI 中见到 identity 运行记录，建议总监确认 |
| #327 | feat/chemistry-issue-6-unit1-data | c7992bb | 三行齐全；analyze No issues；test All tests passed（81 项） | 与 #301、#304 冲突，建议先合本 PR |

## 二、有冲突（1）

| PR | 分支 | 冲突对象 | 说明 |
|---|---|---|---|
| #323 | feat/english-acceptance-data-entry-7 | #320 | 两者同时改动 apps/english/lib/ui/acceptance_page.dart；证据齐全。#320 合并后需变基再合 |

## 三、缺证据（23）

### 3.1 代码 PR：三行格式缺「命令」「结果」（输出已附，sha 一致）

这类 PR 的 head sha 与完整 analyze / test 输出均已齐备，只缺 0018 要求的 `命令:`、`结果:` 两行。补齐即可进入可合并。

| PR | 分支 | head | 其他说明 |
|---|---|---|---|
| #286 | feat/physics-issue-5-f12-stacked | bd9e5d5 | 与 #296、#298、#303、#306 在 apps/physics/lib/entry.dart 冲突 |
| #296 | feat/physics-issue-5-ch03-temperature | 9fd5074 | 同上 |
| #298 | feat/physics-issue-5-ch05-lens-concept | 7a222df | 同上 |
| #303 | feat/physics-issue-5-ch06-mass-density | b2dc48d | 同上 |
| #306 | feat/physics-issue-5-data-loader | 191123c | 同上 |
| #299 | feat/chemistry-issue-6-unit2-level1-6q | 33f0547 | 无冲突 |
| #300 | feat/chemistry-issue-6-guide-safety | 8320780 | 无冲突 |
| #301 | feat/chemistry-issue-6-unit1-match | e1dd0b9 | 与 #304、#327 冲突（README、entry.dart、pubspec.yaml） |
| #304 | feat/chemistry-issue-6-drop-level2 | f1abd02 | 与 #301、#327 冲突（README、entry.dart） |

### 3.2 代码 PR：其他缺证据

| PR | 分支 | 问题 | 建议 |
|---|---|---|---|
| #290 | feat/physics-issue-5-ch02-sound-use | 当前 head b283621 与 main 无差异（changed_files 0）；正文的验证输出对应已撤回的 f8357c4 | 建议总监决定是否关闭（本快照不关闭） |

### 3.3 sha 不一致（证据指向旧 head）

| PR | 分支 | 正文记录 | 当前 head | 说明 |
|---|---|---|---|---|
| #309 | docs/wbs-math | 5c5a41e | 7699450 | 正文历次修订的 head 均与当前不符 |
| #310 | docs/wbs-chinese | 5b49f8f | 0408827 | 正文记录的 head 与当前不符 |

### 3.4 文档 PR：无三行证据

文档 PR 在 0018 中未单独说明。下列 PR 缺 `命令:` / `结果:` 行，待总监裁定文档类是否可写「不适用」。

| PR | 分支 | 说明 |
|---|---|---|
| #259 | design/math-unit02-guide | 设计草稿，head 与当前一致，无三行 |
| #289 | feat/chemistry-issue-6-unit3-design | 设计草案，正文无 head sha |
| #307 | docs/wbs-english | WBS，无 head sha |
| #311 | docs/wbs-physics | WBS，正文提及 head 18dc5e4（与当前一致），无三行 |
| #312 | docs/wbs-shared | WBS，无 head sha |
| #313 | docs/wbs-chemistry | WBS，无 head sha |
| #314 | feat/shared-question-model-23 | 三行齐全，但 命令为「无」、结果为「不适用」，待裁定 |
| #316 | docs/finalize-queue | 定稿待审清单，无 head sha |
| #317 | docs/inventory-verified | 核对表，正文提及 head d78d433（与当前一致），无三行 |
| #319 | docs/design-prereview | 预审意见，无 head sha |
| #325 | docs/planning-schedule-draft | 第一单元进度计划草案，无 head sha；与 WBS 系列（#307–#313）的排期范围是否重叠，未逐行核对 |

## 四、与其他 PR 重复（3）

| PR | 分支 | 重复对象 |
|---|---|---|
| #318 | docs/merge-queue | 合并队列快照，与 #324、#326 及本次快照重复 |
| #324 | docs/merge-queue-2026-12-03 | 同上 |
| #326 | docs/merge-queue-snapshot-2026-12-03 | 同上 |

建议保留一个队列快照 PR，其余关闭。本快照不关闭任何 PR。

## 五、冲突矩阵（相对各自 head 的两两检查）

- 与 main：32 个中仅检查了带代码的 PR，均可干净合并。
- 两两冲突：
  - physics：#286 / #296 / #298 / #303 / #306 之间互相冲突（entry.dart）；#286 与 #298、#286 与 #303 无冲突。
  - chemistry：#301 / #304 / #327 之间互相冲突（README.md、entry.dart，#301 与 #327 还有 pubspec.yaml）。
  - english：#320 / #323 互相冲突（acceptance_page.dart）。
  - physics 与 chemistry、english 与其他学科之间未发现冲突。

## 六、建议合并顺序（待总监确认）

1. 直接可合：#302、#321、#322。
2. 各组先合一个：#320（再合 #323 变基）、#327（再合 #304、#301 变基）。
3. 补齐三行证据后再排：physics 五个 PR 按 #286 → #298 → #303 → #296 → #306 的顺序合并（各自补证据，再依次变基）。
4. 文档类：待总监裁定「不适用」写法后再处理。

## 七、说明

- 本快照基于 PR 描述与 GitHub 的 mergeable 字段；未在本地重跑 Flutter / Java 测试（本环境无 Flutter SDK）。
- 所有判断以 PR 描述中的证据为准，未逐行复核输出的真实性。
