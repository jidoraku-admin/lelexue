# 合并队列快照（2026-12-03）

- 依据：docs/decisions/0018 §一、§二（PR 描述固定三行 `head: <sha>`、`命令:`、`结果:`，附完整测试输出，且与当前 head 一致）。
- 快照基准：origin/main `3e08254`；PR 数据取自 GitHub REST，`mergeable_state` 为快照时刻值。
- 本快照不合并、不关闭任何 PR。合并由项目总监在 #68 确认后执行。
- 快照之后 head 可能变化，以当时的 head sha 为准重新判断。

## 一、结论汇总

| 建议 | 数量 | 说明 |
|---|---|---|
| 可合并 | 5 | 无冲突，head sha 与证据一致，测试输出通过 |
| 有冲突 | 15 | 与 main 冲突（`mergeable_state: dirty`），需先解决 |
| 缺证据 | 15 | 包括：纯文档无测试输出 12 个；证据 sha 与 head 不符或无实际改动 3 个 |
| 与其他 PR 重复 | 见第三节 | 按主题重复或互相覆盖，可能与上表重叠 |

合计 35 个开放 PR。

## 二、逐个判断

### 可合并（5）

| PR | 分支 | 学科/类型 | 证据要点 |
|---|---|---|---|
| #299 | feat/chemistry-issue-6-unit2-level1-6q | 化学 开发 | head 全 sha 一致；analyze 无问题；test 82 项通过 |
| #378 | feat/shared-login-api-23 | 共通 开发（S-15 登录接口） | head 全 sha 一致；Maven 53 项通过，BUILD SUCCESS。注：合并不等于上线，上线前仍须法务复核（个人信息条款） |
| #392 | feat/math-items-judge-test-3 | 数学 开发（测试） | head 短 sha `ce7239b` 与 head 一致；analyze 无问题；test 45 项通过 |
| #399 | feat/chinese-issue-4-loader-param | 语文 开发 | head 短 sha `dd99e89` 与 head 一致；analyze 与 test 通过（44 项） |
| #302 | feat/math-mastery-rules-f6 | 数学 数据文件（掌握规则） | head 短 sha `f856cc5` 与 head 一致；附 `MasteryRuleLoaderTest` 28 项通过及加载输出。本 PR 未动 Flutter 代码，未附 Flutter 输出，原因已在 PR 中说明 |

### 有冲突（15）

代码 PR（证据完整，但需先解决与 main 的冲突）：

| PR | 分支 | 备注 |
|---|---|---|
| #286 | feat/physics-issue-5-f12-stacked | 与 #290 同改 `entry.dart` 入口列表 |
| #296 | feat/physics-issue-5-ch03-temperature | 证据完整，head 已合并旧 main，main 再次前进后冲突 |
| #298 | feat/physics-issue-5-ch05-lens-concept | 证据完整 |
| #303 | feat/physics-issue-5-ch06-mass-density | 证据完整 |
| #304 | feat/chemistry-issue-6-drop-level2 | 证据完整；与 #327 同属化学第一单元 |
| #327 | feat/chemistry-issue-6-unit1-data | 证据完整；改动 15 个文件，与 #304 有重叠 |

纯文档 PR（WBS 类，均与 main 冲突）：#343、#346、#347、#349、#350、#365、#367、#369、#373。

### 缺证据（15）

证据 sha 不符或无实际改动（3）：

| PR | 原因 |
|---|---|
| #404 | 证据写的是 `14d8478`，当前 head 为 `7116d6b`，证据与 head 不符。其余证据完整，补跑后可再判断 |
| #366 | 证据写的是 `7c2339b`，当前 head 为 `b3d9159`，不符；且 `changed_files` 为 0，与 PR 描述「只改 wbs-math.md」不一致 |
| #290 | 作者已在描述中建议关闭：撤回后相对 main 无实际改动；当前 head `b283621` 无对应测试输出，证据对应的是已撤回的 `f8357c4`。changed_files 为 0 |

纯文档 PR，无测试输出（12）。0018 §二 未对纯文档作豁免，按字面规则判为缺证据；是否豁免请总监裁定：

#259（数学设计草稿）、#289（化学第三单元设计，描述中无 head sha）、#316（定稿待审清单）、#317 与 #382（游戏功能盘点核对）、#319（设计稿预审意见）、#325（第一单元进度计划草案）、#357 与 #383（合并队列快照）、#375（化学 WBS 第一至第七单元）、#400（化学 WBS 按单元总览）、#401（共通 WBS 总览表）。

## 三、与其他 PR 重复或互相覆盖

- #357 与 #383：均为「合并队列快照」，且都改写 `docs/planning/merge-queue.md`，互相冲突。建议只保留一份。
- #317 与 #382：均为「游戏功能盘点核对」，改写 `docs/planning/inventory-verified.md`。#382 为后续版本。
- #343 与 #365：均改写 `docs/planning/wbs-english.md`，主题相同。
- #346 与 #367：均改写 `docs/planning/wbs-math.md`，#367 为后续修订（r11 对 r9）。另 #366 同样涉及数学 WBS。
- #347 与 #369：均改写 `docs/planning/wbs-chinese.md`，#369 为后续修订（修订 7 对修订 6）。
- #349、#375、#400：均为化学 WBS 总览，主题重叠。
- #350 与 #401：共通 WBS。#350 改写 `wbs-shared.md`，#401 另建 `wbs-shared-matrix` 新文件并声明不覆盖活表，两者内容部分重叠。
- #286 与 #290：均改 `apps/physics/lib/entry.dart` 的入口列表。#290 已撤回，建议关闭。
- #299、#304、#327：均属化学，其中 #304 与 #327 都与 main 冲突，需协调顺序。

## 四、建议的处理顺序（供总监在 #68 确认）

1. 先合并可合并的 5 个：#299、#378、#392、#399、#302。
2. 请作者处理有冲突的代码 PR，优先 #304 与 #327（化学第一单元协调）以及物理 #286、#296、#298、#303。
3. 请对 #404、#366 补跑证据（sha 与当前 head 对应）。
4. 请总监裁定纯文档 PR 是否适用 0018 的豁免；若不豁免，请作者补测试命令或说明。
5. 对重复的文档 PR，请总监指定保留的一份后关闭其余。

## 五、说明

- 本快照由项目总监（合并队列支线）生成，仅为判断，未执行任何合并或关闭。
- 378 合并不等于上线，上线前须经法务复核。
