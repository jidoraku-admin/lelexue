# 合并队列快照（2026-12-03，定时运行）

【项目总监｜全项目｜#68】

- 依据：决定 0018 第一、二节（合并条件：PR 描述含 head sha、命令、结果三行；附完整测试输出；sha 与当前 head 一致）。
- 基线：origin/main 870ed65。开放 PR 共 34 个（代码 16、文档 18）。
- 本快照只判断、不合并、不关闭、不留言。合并由总监在 #68 确认后执行。
- GitHub 的 `mergeable` 字段：34 个 PR 均为 `true`（仅 #312 为 `unstable`，即有检查未通过或未完成）。下文「有冲突」指文件级重叠，GitHub 当前不报冲突。

## 汇总

| 判定 | 数量 | PR |
|---|---|---|
| 可合并 | 4 | #320、#321、#323、#327 |
| 缺证据（代码） | 12 | #286、#290、#296、#298、#299、#300、#301、#302、#303、#304、#306、#322 |
| 缺证据（文档） | 8 | #289、#307、#312、#313、#316、#317、#319、#325 |
| 待总监裁定（文档，sha 一致） | 5 | #259、#309、#310、#311、#314 |
| 与其他 PR 重复 | 5 | #318、#324、#326、#328、#330 |
| 有冲突 | 0（GitHub 未报冲突；见「文件重叠」） | — |

## 一、代码 PR（16 个）

| PR | 分支 | head | 判定 | 说明 |
|---|---|---|---|---|
| #327 | chemistry-issue-6-unit1-data | c7992bb | 可合并 | sha 一致；三行齐全；analyze 与 test（81 项）完整输出。与 #301、#304 同改 `apps/chemistry/lib/entry.dart`、README、`pubspec.yaml`，合并后另两个需复核。 |
| #321 | feat/english-daily-plan-7 | 981496c | 可合并 | sha 一致；三行齐全；analyze 无问题，test 148 项全部通过。 |
| #320 | feat/english-analytics-events-7 | b2fe01b | 可合并 | sha 一致；三行齐全；analyze 无问题，test 144 项全部通过。与 #323 同改 `acceptance_page.dart`，先合一个，另一个需复核。 |
| #323 | feat/english-acceptance-data-entry-7 | d7f5bdb | 可合并 | 短 sha 与 head 一致；三行齐全；analyze 无问题，test 140 项全部通过。与 #320 同改 `acceptance_page.dart`。 |
| #322 | feat/shared-parent-login-23 | 3dcae68 | 缺证据 | 只跑了 5 个窄测试类（21 项）。完整测试依赖 CI MySQL 工作流，PR 未附运行链接（0018 第二节）。 |
| #302 | feat/math-mastery-rules-f6 | f856cc5 | 缺证据 | 三行齐全、sha 一致；但只附了 `Tests run: 28` 与 `LOADED OK` 摘要行，缺完整 mvn 输出。 |
| #306 | feat/physics-issue-5-data-loader | 191123c | 缺证据（格式） | sha 与完整 analyze/test 输出齐全，但缺「命令」「结果」标签行。与 #286、#296、#298、#303 同改 `apps/physics/lib/entry.dart`。 |
| #304 | feat/chemistry-issue-6-drop-level2 | f1abd02 | 缺证据（格式） | 同上，缺标签行。与 #301、#327 同改 chemistry `entry.dart`。 |
| #303 | feat/physics-issue-5-ch06-mass-density | b2dc48d | 缺证据（格式） | 同上，缺标签行。physics `entry.dart` 重叠。 |
| #301 | feat/chemistry-issue-6-unit1-match | e1dd0b9 | 缺证据（格式） | 同上，缺标签行。chemistry `entry.dart`、README、`pubspec.yaml` 重叠。 |
| #300 | feat/chemistry-issue-6-guide-safety | 8320780 | 缺证据（格式） | sha 与完整输出齐全，缺标签行。 |
| #299 | feat/chemistry-issue-6-unit2-level1-6q | 33f0547 | 缺证据（格式） | sha 与完整输出齐全，缺标签行。 |
| #298 | feat/physics-issue-5-ch05-lens-concept | 7a222df | 缺证据（格式） | 同上，缺标签行。physics `entry.dart` 重叠。 |
| #296 | feat/physics-issue-5-ch03-temperature | 9fd5074 | 缺证据（格式） | 同上，缺标签行。physics `entry.dart` 重叠。 |
| #286 | feat/physics-issue-5-f12-stacked | bd9e5d5 | 缺证据（格式） | sha 与完整输出齐全（输出为本机 Windows 检出运行），缺标签行。physics `entry.dart` 重叠。 |
| #290 | feat/physics-issue-5-ch02-sound-use | b283621 | 缺证据 | 验证输出对应 f8357c4，不是当前 head b283621。PR 相对 main 已无文件改动（0 个文件），作者正文建议关闭。本快照不关闭，由总监决定。 |

## 二、文档 PR（18 个）

文档 PR 的测试条款 0018 未作规定，#318 已请总监裁定。下表只按 sha 与标注情况判断。

| PR | 分支 | 判定 | 说明 |
|---|---|---|---|
| #259 | design/math-unit02-guide | 待总监裁定 | head 8357a67 与正文一致；仅文档。 |
| #309 | docs/wbs-math | 待总监裁定 | head 2afe98c 与正文一致；仅文档。 |
| #310 | docs/wbs-chinese | 待总监裁定 | head 78d2288 与正文一致；仅文档。 |
| #311 | docs/wbs-physics | 待总监裁定 | head ebf2d41 与正文一致；仅文档。 |
| #314 | feat/shared-question-model-23 | 待总监裁定 | head 5067e08 与正文一致；命令「无」，结果「不适用」。 |
| #289 | feat/chemistry-issue-6-unit3-design | 缺证据 | 正文无 sha。 |
| #307 | docs/wbs-english | 缺证据 | 正文标注的 sha（fa8f5cf）与当前 head 不一致。 |
| #312 | docs/wbs-shared | 缺证据 | 正文无 sha；mergeable_state 为 unstable。 |
| #313 | docs/wbs-chemistry | 缺证据 | 正文无 sha。 |
| #316 | docs/finalize-queue | 缺证据 | 正文无 sha。 |
| #317 | docs/inventory-verified | 缺证据 | 正文讨论的是历史 head（a6931de、d78d433 等），未标注当前 head 3cc43cd。 |
| #319 | docs/design-prereview | 缺证据 | 正文无 sha。 |
| #325 | docs/planning-schedule-draft | 缺证据 | 正文无 sha。 |
| #318 | docs/merge-queue | 与其他 PR 重复 | 同写 `docs/planning/merge-queue.md`。 |
| #324 | docs/merge-queue-2026-12-03 | 与其他 PR 重复 | 同上。 |
| #326 | docs/merge-queue-snapshot-2026-12-03 | 与其他 PR 重复 | 同上。 |
| #328 | docs/merge-queue-live-2026-12-03 | 与其他 PR 重复 | 同上。 |
| #330 | docs/merge-queue-2026-12-03-director | 与其他 PR 重复 | 同上。建议保留 #330 为总监版本，其余关闭，待 #68 确认。 |

## 三、文件重叠（合并顺序风险）

- `apps/physics/lib/entry.dart`：#286、#296、#298、#303、#306。
- `apps/chemistry/lib/entry.dart`、`README.md`、`pubspec.yaml`：#301、#304、#327。
- `apps/english/lib/ui/acceptance_page.dart`：#320、#323。

GitHub 当前显示以上 PR 均可合并。每次合并后，同组其他 PR 需重新确认 sha 与测试输出。

## 四、与快照 #330 的差异

- #330 写为「23 个开放 PR、有冲突 #304 与 #323」。本次为 34 个开放 PR，GitHub 当前未报告冲突。
- #328 与 #330 把 #320 与 #323 列为互斥。本次按证据包判定两者都可合并，前提是先合一个后复核另一个。

## 五、待总监决定

1. #290 是否关闭（0 个改动，作者建议关闭）。
2. 文档 PR 是否按 0018 第二节的「命令、结果注明不适用」计入证据（待裁定 5 个）。
3. 第三节文件重叠的合并顺序。
4. 「缺证据（格式）」的 9 个代码 PR：是否接受摘要已齐全、只补标签行即可，还是要求重新提交。
