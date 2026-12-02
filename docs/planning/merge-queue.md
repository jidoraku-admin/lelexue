# 合并队列快照（2026-12-03）

- 状态：项目总监合并队列支线快照，覆盖更新；只做判断，不合并、不关闭任何 PR。合并由总监在 #68 确认后执行。
- 基线：origin/main `369206d`（本轮 fetch 时）。
- 依据：0018 第一节（PR 描述写明 head sha；附完整 analyze/test 输出；结果与 head sha 对应）与第二节（三行格式：`head:`、`命令:`、`结果:`）。
- 开放 PR：26 个（含本快照 PR #318）。

## 结论汇总

| 类别 | 数量 | PR |
|---|---|---|
| 可合并 | 2 | #320、#321 |
| 缺证据（证据齐全，仅缺三行格式） | 9 | #286、#296、#298、#299、#300、#301、#303、#304、#306 |
| 缺证据（无测试输出、输出不对应 head，或纯文档） | 15 | #302、#290、#259、#289、#307、#309、#310、#311、#312、#313、#314、#316、#317、#318、#319 |
| 与其他开放 PR 文本冲突 | 7 | #286、#296、#298、#303、#306、#301、#304 |
| 与 main 冲突 | 0 | — |
| 与其他 PR 完全重复 | 0 | — |
| 建议关闭（无改动） | 1 | #290 |

## 逐个判断

| PR | 分支 | head | 测试证据 | 三行格式 | 与其他开放 PR 的冲突 | 建议 |
|---|---|---|---|---|---|---|
| #320 | feat/english-analytics-events-7 | b2fe01b | analyze 无问题；test 144 项全部通过 | 齐 | 无 | **可合并** |
| #321 | feat/english-daily-plan-7 | 981496c | analyze 无问题；test 148 项全部通过 | 齐 | 无 | **可合并** |
| #286 | feat/physics-issue-5-f12-stacked | bd9e5d5 | 齐（sha 写在小节标题） | 缺 | entry.dart 与 #296、#306 冲突 | 缺证据（补三行）；有冲突 |
| #296 | feat/physics-issue-5-ch03-temperature | 9fd5074 | 齐，68 项 | 缺 | entry.dart 与 #286、#298、#303、#306 冲突 | 缺证据（补三行）；有冲突 |
| #298 | feat/physics-issue-5-ch05-lens-concept | 7a222df | 齐，68 项 | 缺 | entry.dart 与 #296、#303、#306 冲突 | 缺证据（补三行）；有冲突 |
| #299 | feat/chemistry-issue-6-unit2-level1-6q | 33f0547 | 齐，82 项 | 缺 | 无 | 缺证据（补三行） |
| #300 | feat/chemistry-issue-6-guide-safety | 8320780 | 齐，83 项 | 缺 | 无 | 缺证据（补三行） |
| #301 | feat/chemistry-issue-6-unit1-match | e1dd0b9 | 齐，91 项 | 缺 | README.md、entry.dart 与 #304 冲突 | 缺证据（补三行）；有冲突 |
| #302 | feat/math-mastery-rules-f6 | f856cc5 | 未实际加载（本机 JDK 启动失败，仅用 Node 替代校验） | 缺 | 无 | 缺证据（需 MasteryRuleLoader 实测或 CI 结果） |
| #303 | feat/physics-issue-5-ch06-mass-density | b2dc48d | 齐，68 项 | 缺 | entry.dart 与 #296、#298、#306 冲突 | 缺证据（补三行）；有冲突 |
| #304 | feat/chemistry-issue-6-drop-level2 | f1abd02 | 齐，84 项 | 缺 | README.md、entry.dart 与 #301 冲突 | 缺证据（补三行）；有冲突 |
| #306 | feat/physics-issue-5-data-loader | 191123c | 齐 | 缺 | entry.dart 与 #286、#296、#298、#303 冲突 | 缺证据（补三行）；有冲突 |
| #290 | feat/physics-issue-5-ch02-sound-use | b283621 | 输出对应旧 head f8357c4，不对应当前 head | 缺 | 无改动（与 main 无差异） | 缺证据；建议关闭（本快照不关闭） |
| #259 | design/math-unit02-guide | 8357a67 | 无（设计文档） | 缺 | 无 | 缺证据（文档 PR） |
| #289 | feat/chemistry-issue-6-unit3-design | cf4908d | 无（文档） | 缺 | 无 | 缺证据（文档 PR） |
| #307 | docs/wbs-english | 431d65b | 无（文档） | 缺 | 无 | 缺证据（文档 PR） |
| #309 | docs/wbs-math | 05752ea | 无（文档） | 缺 | 无 | 缺证据（文档 PR） |
| #310 | docs/wbs-chinese | ec05fcf | 无（文档） | 缺 | 无 | 缺证据（文档 PR） |
| #311 | docs/wbs-physics | 585bd4a | 无（文档） | 缺 | 无 | 缺证据（文档 PR） |
| #312 | docs/wbs-shared | e954a0e | 无（文档） | 缺 | 无 | 缺证据（文档 PR） |
| #313 | docs/wbs-chemistry | f9b88cb | 无（文档） | 缺 | 无 | 缺证据（文档 PR） |
| #314 | feat/shared-question-model-23 | 5067e08 | 写明「不适用」，无 analyze/test | 齐（命令/结果为「无」「不适用」） | 无 | 缺证据（文档 PR，见下方第 1 条） |
| #316 | docs/finalize-queue | 53de727 | 无（文档） | 缺 | 无 | 缺证据（文档 PR） |
| #317 | docs/inventory-verified | 74fdc02 | 无（文档） | 缺 | 无 | 缺证据（文档 PR） |
| #318 | docs/merge-queue | feaf433 | 本快照 PR，本次覆盖更新 | 缺 | 无 | 缺证据（文档 PR） |
| #319 | docs/design-prereview | 27da572 | 无（文档） | 缺 | 无 | 缺证据（文档 PR） |

注：所有 26 个 PR 的 head 与对应远端分支一致；26 个 PR 的 mergeable_state 均为 clean（相对 main 无冲突）。

## 需总监裁定

1. **纯文档 PR（13 个）**：0018 第一节的证据条件是「完整测试输出」，纯文档 PR 没有测试输出，按字面全部缺证据。请裁定是否为纯文档 PR 设豁免（例如「命令: 无 / 结果: 不适用」即可合并）。若豁免，#314 即可进入可合并。
2. **#290**：文件差异为空，输出对应的是撤回前的 f8357c4。建议关闭，本快照不关闭。
3. **#302**：未实际运行 `MasteryRuleLoader`，仅 Node 静态校验。需要 CI 或本地实测结果后再判断。
4. **物理 entry.dart 冲突链**：#286、#296、#298、#303、#306 两两中有多组冲突（见上表）。建议一次只合并一个，其余 rebase 后重新出证据。合并顺序请总监定。
5. **化学 #301 与 #304**：README.md 与 entry.dart 冲突，需先定先后。
6. **三行格式**：标注为「仅缺三行格式」的 9 个 PR，证据内容已齐，补上 `head:`、`命令:`、`结果:` 三行后即可按 0018 进入判断。

## 与上一版快照的差异

- 上一版（#318 原内容）把 #320 列为可合并、#286 与 #301 列为需裁定、五个 PR 列为「决定冲突」。本版改按 0018 第一、二节的证据条件逐个核对，并增加两两文本冲突检查（git merge-tree）。
- 上一版的 #296、#298、#299、#303、#304 的「决定冲突」未在本版复核，本版不作结论。

