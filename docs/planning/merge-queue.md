# 合并队列快照（2026-12-03）

- 状态：合并队列快照，待总监审核；本文件只记录判断，不合并、不关闭任何 PR。
- 依据：docs/decisions/0018 第一、二节（sha 一致、「命令」「结果」三行、完整测试输出）。
- 合并：由总监在 #68 确认后执行。
- 方法：以 gh api 读取 42 个开放 PR 的描述、head sha、变更文件与 mergeable 状态；未在本地重跑测试，测试证据以 PR 描述所贴输出为准。
- mergeable「待 GitHub 计算」表示 GitHub 尚未给出结果，需在合并前复查。

## 汇总

- 可合并：6 个（#392、#399、#404、#378、#302、#327）
- 缺证据：12 个（代码 6 个，文档 6 个）
- 有冲突：2 个（#296、#298）
- 与其他 PR 重复：22 个（合并队列、盘点、WBS 同文件组）

## 判定说明

- 可合并：head sha 与当前 head 一致，三行（head、命令、结果）与完整测试输出齐全，GitHub 未报冲突。
- 缺证据：sha 不一致、缺「命令」或「结果」行、差异为空，或仅文档且无测试行。文档类的写法需总监给出规则（见下）。
- 有冲突：GitHub 报告 dirty。
- 与其他 PR 重复：同一文件或同一主题的多个 PR，建议保留一个，其余由总监决定是否关闭。

## 逐条清单

| PR | 判定 | 分支 | head | mergeable | 依据与备注 |
|---|---|---|---|---|---|
| #302 | 可合并 | `feat/math-mastery-rules-f6` | `f856cc5` | 可算（无冲突） | sha f856cc5 一致；三行齐全；Tests run 28、0 失败，退出码 0；注：文件在 services/data-platform，合并前请确认归属 |
| #327 | 可合并 | `feat/chemistry-issue-6-unit1-data` | `c7992bb` | 待 GitHub 计算 | sha c7992bb 一致；三行齐全；analyze 无问题，test 81 项全部通过；注：与 #304 同改化学第一单元 README，二者先后合并需 rebase |
| #378 | 可合并 | `feat/shared-login-api-23` | `8d3e609` | 待 GitHub 计算 | sha 8d3e609 一致；三行齐全；Maven Tests run 53、0 失败，BUILD SUCCESS；注：上线前仍须法务复核（0019/0020） |
| #392 | 可合并 | `feat/math-items-judge-test-3` | `ce7239b` | 待 GitHub 计算 | sha 一致；三行齐全；analyze No issues；test 45 项全部通过 |
| #399 | 可合并 | `feat/chinese-issue-4-loader-param` | `dd99e89` | 待 GitHub 计算 | sha 一致；三行齐全；analyze No issues；test 44 项全部通过 |
| #404 | 可合并 | `feat/shared-reward-widgets-23` | `7116d6b` | 待 GitHub 计算 | sha 7116d6b 一致；三行齐全；shared/hub analyze 与 test 全部通过（27 + 4 项）；注：动 packages/shared，为共通范围 |
| #296 | 有冲突 | `feat/physics-issue-5-ch03-temperature` | `9fd5074` | 冲突（dirty） | sha 9fd5074 一致；test（+68）输出完整；GitHub 报告冲突（dirty）；缺「命令」「结果」行；与 #298、#303、#286 同改 apps/physics/lib/entry.dart |
| #298 | 有冲突 | `feat/physics-issue-5-ch05-lens-concept` | `7a222df` | 冲突（dirty） | sha 7a222df 一致；test（+68）输出完整；GitHub 报告冲突（dirty）；缺「命令」「结果」行；同改 entry.dart |
| #259 | 缺证据 | `design/math-unit02-guide` | `8357a67` | 可算（无冲突） | 仅文档（数学第 2 岛向导文案草稿），无「命令」「结果」行，无测试输出；按 0018 文档类写法待总监定 |
| #286 | 缺证据 | `feat/physics-issue-5-f12-stacked` | `bd9e5d5` | 待 GitHub 计算 | sha bd9e5d5 一致；analyze 与 test（+73）输出完整；缺「命令」行；与 #290 同属物理第二章 |
| #289 | 缺证据 | `feat/chemistry-issue-6-unit3-design` | `cf4908d` | 待 GitHub 计算 | 仅文档（化学第三单元设计草案（docs/product/chemistry.md）），无「命令」「结果」行，无测试输出；按 0018 文档类写法待总监定 |
| #290 | 缺证据 | `feat/physics-issue-5-ch02-sound-use` | `b283621` | 可算（无冲突） | sha b283621 一致但差异为空（0 文件变更），须核对是否遗漏提交；缺三行与测试行 |
| #299 | 缺证据 | `feat/chemistry-issue-6-unit2-level1-6q` | `33f0547` | 待 GitHub 计算 | sha 33f0547 一致；analyze 与 test（+82）输出完整；缺「命令」行 |
| #303 | 缺证据 | `feat/physics-issue-5-ch06-mass-density` | `b2dc48d` | 待 GitHub 计算 | sha b2dc48d 一致；analyze 与 test（+68）输出完整；缺「命令」「结果」行 |
| #304 | 缺证据 | `feat/chemistry-issue-6-drop-level2` | `f1abd02` | 待 GitHub 计算 | sha f1abd02 一致；analyze 与 test（+84）输出完整；缺「命令」行；与 #327 同改化学第一单元 README |
| #316 | 缺证据 | `docs/finalize-queue` | `8a12714` | 可算（无冲突） | 仅文档（定稿待审清单），无「命令」「结果」行，无测试输出；按 0018 文档类写法待总监定 |
| #319 | 缺证据 | `docs/design-prereview` | `54ba8de` | 待 GitHub 计算 | 仅文档（设计稿四维度预审意见），无「命令」「结果」行，无测试输出；按 0018 文档类写法待总监定 |
| #325 | 缺证据 | `docs/planning-schedule-draft` | `56de6fc` | 待 GitHub 计算 | 仅文档（第一单元进度计划草案），无「命令」「结果」行，无测试输出；按 0018 文档类写法待总监定 |
| #366 | 缺证据 | `feat/math-wbs-ma22-dep-3` | `b3d9159` | 待 GitHub 计算 | PR 描述写的 head 为 7c2339b，与当前 head b3d9159 不一致；差异为空（0 文件）；另与 #416、#367、#346 同改 wbs-math.md |
| #373 | 缺证据 | `docs/wbs-physics` | `1d41e65` | 待 GitHub 计算 | 仅文档（物理 WBS 按章视图），无「命令」「结果」行，无测试输出；按 0018 文档类写法待总监定 |
| #317 | 与其他 PR 重复 | `docs/inventory-verified` | `1e2ba99` | 可算（无冲突） | 同属「游戏功能盘点」同文件/同主题；与 #425、#382 重复，建议保留一个 |
| #343 | 与其他 PR 重复 | `docs/wbs-english-2026-12-03` | `ed128bc` | 待 GitHub 计算 | 同属「英语 WBS」同文件/同主题；与 #415、#365 重复，建议保留一个 |
| #346 | 与其他 PR 重复 | `docs/wbs-math-r9` | `1673875` | 待 GitHub 计算 | 同属「数学 WBS」同文件/同主题；与 #416、#367 重复，建议保留一个 |
| #347 | 与其他 PR 重复 | `docs/wbs-chinese-rev6` | `ac4cce2` | 待 GitHub 计算 | 同属「语文 WBS」同文件/同主题；与 #419、#369 重复，建议保留一个 |
| #349 | 与其他 PR 重复 | `docs/wbs-chemistry-rev6` | `9b605e1` | 待 GitHub 计算 | 同属「化学 WBS」同文件/同主题；与 #422、#400、#375 重复，建议保留一个 |
| #350 | 与其他 PR 重复 | `docs/wbs-shared-2026-12-03` | `365a538` | 待 GitHub 计算 | 同属「共通 WBS」同文件/同主题；与 #423、#401 重复，建议保留一个 |
| #357 | 与其他 PR 重复 | `docs/merge-queue-director-2026-12-03` | `5850e34` | 待 GitHub 计算 | 同属「合并队列快照」同文件/同主题；与 #408、#383 重复，建议保留一个 |
| #365 | 与其他 PR 重复 | `docs/wbs-english-refresh-2026-12-03` | `da28c54` | 待 GitHub 计算 | 同属「英语 WBS」同文件/同主题；与 #415、#343 重复，建议保留一个 |
| #367 | 与其他 PR 重复 | `docs/wbs-math-r11` | `fd27a67` | 待 GitHub 计算 | 同属「数学 WBS」同文件/同主题；与 #416、#346 重复，建议保留一个 |
| #369 | 与其他 PR 重复 | `docs/wbs-chinese` | `a90b6e4` | 待 GitHub 计算 | 同属「语文 WBS」同文件/同主题；与 #419、#347 重复，建议保留一个 |
| #375 | 与其他 PR 重复 | `docs/wbs-chemistry-2026-12-03` | `d9be141` | 待 GitHub 计算 | 同属「化学 WBS」同文件/同主题；与 #422、#400、#349 重复，建议保留一个 |
| #382 | 与其他 PR 重复 | `docs/inventory-verified-2026-12-03` | `a77395f` | 待 GitHub 计算 | 同属「游戏功能盘点」同文件/同主题；与 #425、#317 重复，建议保留一个 |
| #383 | 与其他 PR 重复 | `docs/merge-queue-2026-12-03-sched` | `a43f837` | 待 GitHub 计算 | 同属「合并队列快照」同文件/同主题；与 #408、#357 重复，建议保留一个 |
| #400 | 与其他 PR 重复 | `docs/wbs-chemistry-unit-overview` | `7a34e3d` | 待 GitHub 计算 | 同属「化学 WBS」同文件/同主题；与 #422、#375、#349 重复，建议保留一个 |
| #401 | 与其他 PR 重复 | `docs/wbs-shared-matrix-2026-12-03` | `e6f1507` | 待 GitHub 计算 | 同属「共通 WBS」同文件/同主题；与 #423、#350 重复，建议保留一个 |
| #408 | 与其他 PR 重复 | `docs/merge-queue-2026-12-03-run` | `78b2119` | 待 GitHub 计算 | 同属「合并队列快照」同文件/同主题；与 #383、#357 重复，建议保留一个 |
| #415 | 与其他 PR 重复 | `docs/wbs-english-features-2026-12-03` | `5295ad1` | 待 GitHub 计算 | 同属「英语 WBS」同文件/同主题；与 #365、#343 重复，建议保留一个 |
| #416 | 与其他 PR 重复 | `docs/wbs-math-r13` | `5b5725a` | 待 GitHub 计算 | 同属「数学 WBS」同文件/同主题；与 #367、#346 重复，建议保留一个 |
| #419 | 与其他 PR 重复 | `docs/wbs-chinese-features-2026-12-03` | `afecda6` | 待 GitHub 计算 | 同属「语文 WBS」同文件/同主题；与 #369、#347 重复，建议保留一个 |
| #422 | 与其他 PR 重复 | `docs/wbs-chemistry-v2` | `c92d05f` | 待 GitHub 计算 | 同属「化学 WBS」同文件/同主题；与 #400、#375、#349 重复，建议保留一个 |
| #423 | 与其他 PR 重复 | `docs/wbs-shared-v7-2026-12-03` | `7cae789` | 待 GitHub 计算 | 同属「共通 WBS」同文件/同主题；与 #350、#401 重复，建议保留一个 |
| #425 | 与其他 PR 重复 | `docs/inventory-verified-cross-check` | `1a9a758` | 可算（无冲突） | 同属「游戏功能盘点」同文件/同主题；与 #382、#317 重复，建议保留一个 |

## 待总监决定的事项

1. 文档类 PR（仅 .md、无测试）是否适用 0018 三行。建议规定：「命令：不适用」「结果：仅文档，已自检」即可。
2. 代码类 PR 多数缺「命令」行，是否按格式补齐后再合并，或由总监放宽。
3. 重复组（合并队列、盘点、各学科 WBS）建议各留最新一版，其余关闭；本快照不关闭任何 PR。
4. #290 与 #366 差异为空，需作者核对分支是否遗漏提交。
5. #296、#298 冲突需作者 rebase；二者及 #303、#286 同改 `apps/physics/lib/entry.dart`，合并顺序需统一安排。

签名：【项目总监｜全项目｜#68】
