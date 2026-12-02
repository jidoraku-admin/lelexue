# 合并队列快照（2026-12-03）

签名：【项目总监｜全项目｜#68】
状态：待总监审核。本快照不合并、不关闭任何 PR；合并由总监在 #68 确认后执行。
依据：0018 第一、二节（PR 描述写明 `head: <sha>`，附 `命令:` 与 `结果:` 三行及完整 analyze/test 输出或 CI 链接，且结果与 head sha 对应）。

## 一、汇总

- 开放 PR：28 个（REST 查询时点，base 均为 main）。
- 可合并：4 个（#323、#321、#320、#302）。
- 缺证据：24 个（代码 11 个，其中 #322 为部分证据；文档与设计类 13 个）。
- 有冲突：0 个（全部对 main 显示 mergeable = clean）。
- 有合并顺序冲突风险：3 组（见第四节）。
- 与其他 PR 重复：未发现内容完全重复。

## 二、可合并（4）

| PR | 分支 | 范围 | head（短） | 证据 | 备注 |
|---|---|---|---|---|---|
| #323 | feat/english-acceptance-data-entry-7 | 英语 #7 | d7f5bdb | flutter analyze：No issues；flutter test：140 项全部通过 | head 行为“分支名 (短 sha)”，短 sha 与当前 head 一致；与 #320 同改 acceptance_page.dart |
| #321 | feat/english-daily-plan-7 | 英语 #7 | 981496c | flutter analyze：No issues；flutter test：148 项，All tests passed，退出码 0 | 无冲突 |
| #320 | feat/english-analytics-events-7 | 英语 #7 | b2fe01b | flutter analyze：No issues；flutter test：144 项，All tests passed | 与 #323 同改 acceptance_page.dart，先合者后，另一方需 rebase 并重跑证据 |
| #302 | feat/math-mastery-rules-f6 | 数学 #3 | f856cc5 | mvn test MasteryRuleLoaderTest：28 项通过；MasteryRuleLoader.load 实际加载 math.json：LOADED OK，退出码 0 | 改动在 services/data-platform 下（依 #92 裁定由学科提交，非数学负责目录）；“加载 OK”一行来自单文件程序而非 mvn 套件，总监可酌情接受 |

## 三、缺证据（24）

### 代码类（11）

| PR | 分支 | 范围 | head（短） | 缺什么 |
|---|---|---|---|---|
| #322 | feat/shared-parent-login-23 | 共通 #23 | 3dcae68 | 三行格式齐全，窄范围 21 项通过；但完整套件本地失败（无 MySQL），描述未附 CI MySQL 工作流链接。按 0018 §二需补 CI 运行链接 |
| #306 | feat/physics-issue-5-data-loader | 物理 #5 | 191123c | 无 命令 / 结果 行，无测试输出 |
| #304 | feat/chemistry-issue-6-drop-level2 | 化学 #6 | f1abd02 | 同上 |
| #303 | feat/physics-issue-5-ch06-mass-density | 物理 #5 | b2dc48d | 同上 |
| #301 | feat/chemistry-issue-6-unit1-match | 化学 #6 | e1dd0b9 | 同上 |
| #300 | feat/chemistry-issue-6-guide-safety | 化学 #6 | 8320780 | 同上 |
| #299 | feat/chemistry-issue-6-unit2-level1-6q | 化学 #6 | 33f0547 | 同上 |
| #298 | feat/physics-issue-5-ch05-lens-concept | 物理 #5 | 7a222df | 同上 |
| #296 | feat/physics-issue-5-ch03-temperature | 物理 #5 | 9fd5074 | 同上 |
| #286 | feat/physics-issue-5-f12-stacked | 物理 #5 | bd9e5d5 | 同上 |
| #290 | feat/physics-issue-5-ch02-sound-use | 物理 #5 | b283621 | 同上；另外变更文件数为 0，diff 为空，需学科核实分支内容 |

### 文档与设计类（13）

0018 §二未对文档类设豁免。以下 PR 按严格口径列为缺证据，总监需决定是否按文档豁免（若豁免，按 head sha 核对后可直接合并）。

| PR | 分支 | head（短） | 说明 |
|---|---|---|---|
| #319 | docs/design-prereview | d7d98f8 | 设计稿预审意见，无命令行 |
| #318 | docs/merge-queue | 3eb64b2 | 本快照的上一版（同一分支），本次覆盖更新 |
| #317 | docs/inventory-verified | 4fb7a43 | 游戏功能盘点核对表，无命令行 |
| #316 | docs/finalize-queue | 1cde877 | 定稿待审清单，无命令行 |
| #314 | feat/shared-question-model-23 | 5067e08 | 命令写“无”，结果写“不适用” |
| #313 | docs/wbs-chemistry | ab09dd5 | WBS 规划，无命令行 |
| #312 | docs/wbs-shared | 47f7070 | WBS 规划，无命令行 |
| #311 | docs/wbs-physics | 585bd4a | WBS 规划，无命令行 |
| #310 | docs/wbs-chinese | 5b49f8f | WBS 规划，无命令行 |
| #309 | docs/wbs-math | e91d710 | 描述含多个 head 行，末个与当前 head 一致；无命令结果行 |
| #307 | docs/wbs-english | 3ec3ba7 | WBS 规划，无命令行 |
| #289 | feat/chemistry-issue-6-unit3-design | cf4908d | 化学第三单元设计草案（v0.19）。设计稿应走 stage:design-final 定稿，不宜按合并处理 |
| #259 | design/math-unit02-guide | 8357a67 | 描述有 head 行，无命令与结果行；设计草稿，同上需走定稿 |

## 四、合并顺序冲突风险（依次合并时需 rebase）

- 物理 `apps/physics/lib/entry.dart` 被 #306、#303、#298、#296、#286 同时修改。合并其中一个后，其余需 rebase 并重新提供证据。
- 英语 `apps/english/lib/ui/acceptance_page.dart` 被 #323 与 #320 同时修改。
- 化学 `apps/chemistry/README.md` 与 `apps/chemistry/lib/entry.dart` 被 #304 与 #301 同时修改。

## 五、与上一版快照（#318 旧正文）的变化

- 原“可合并”：#320、#321、#322。现 #322 因缺 CI 链接降为缺证据。
- 新增可合并：#323、#302。
- 本次未在任何 PR 下留言。缺什么见第三节，由总监决定是否在合并时留言。

## 六、待总监决定

1. 文档类 13 个 PR 是否按 0018 豁免测试证据。
2. 设计草稿（#289、#259）是否改走 stage:design-final 定稿流程，而非合并。
3. #290 变更为零，是否关闭或由学科核实。
4. #302 改动在数据平台目录，确认是否接受“单文件加载”作为证据。
