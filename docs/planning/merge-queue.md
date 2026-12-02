# 合并队列快照（2026-12-03）

- 生成者：项目总监（合并队列支线）｜#68
- 依据：docs/decisions/0018 第一、二节（PR 描述固定三行 `head: <sha>`、`命令:`、`结果:`，附完整测试输出，且与当前 head sha 一致；不满足则不合并）
- main 基线：`369206d`
- 本快照**不合并、不关闭任何 PR**；合并由总监在 #68 确认后执行。
- 判定：可合并 3 个；缺证据 24 个。
- 冲突说明：GitHub 显示全部 PR 与 main 当前无冲突（mergeable_state=clean）；下表「同文件重叠」指 PR 之间改动同一文件，先合并其一后其余可能冲突。

## 结论一览

| PR | 标题 | 分支 | head | GitHub 状态 | 建议 | 说明 |
|---|---|---|---|---|---|---|
| #259 | [数学][设计] 第 2 岛向导与入口文案草稿（#3） | `design/math-unit02-guide` | `8357a671a` | clean | 缺证据 | 无「命令/结果」行与测试输出；纯文档，请补「命令：无代码变更」「结果：不适用」。stage:design-final，合并不等于总监定稿。 |
| #286 | [物理][开发] 第二章声音的音调观测关：先预测再对照（F12，#5） | `feat/physics-issue-5-f12-stacked` | `bd9e5d55e` | clean | 缺证据 | 无三行证据。与 296/298/303/306 同改 apps/physics/lib/entry.dart，合并后其余需重新检查。 |
| #289 | docs(chemistry): 第三单元设计草案与四维度自审（v0.19，Refs #6） | `feat/chemistry-issue-6-unit3-design` | `cf4908db3` | clean | 缺证据 | 无三行证据与测试输出。 |
| #290 | [物理][开发] 第二章应用关「声的利用与噪声控制」（Refs #5） | `feat/physics-issue-5-ch02-sound-use` | `b283621a3` | clean | 缺证据 | 与 main 无差异（changed_files=0，additions=0），疑似已合并或空分支；建议总监确认后处理（本队列不关闭）。 |
| #296 | [物理][开发] 第三章概念关「温度」（Refs #5） | `feat/physics-issue-5-ch03-temperature` | `9fd50744d` | clean | 缺证据 | 无三行证据。与其他物理 PR 同改 apps/physics/lib/entry.dart（同文件冲突风险）。 |
| #298 | [物理][开发] 第五章概念关「透镜的会聚与发散」（Refs #5） | `feat/physics-issue-5-ch05-lens-concept` | `7a222df78` | clean | 缺证据 | 无三行证据。与其他物理 PR 同改 apps/physics/lib/entry.dart（同文件冲突风险）。 |
| #299 | [化学][开发] 第二单元 1★ 题目补足到每个知识点 6 题（学科内，Refs #6） | `feat/chemistry-issue-6-unit2-level1-6q` | `33f054712` | clean | 缺证据 | 无三行证据与测试输出。 |
| #300 | [化学][开发] 烧杯固定安全提示（练习页每题顶部，#6） | `feat/chemistry-issue-6-guide-safety` | `832078042` | clean | 缺证据 | 无三行证据与测试输出。 |
| #301 | feat(chemistry): 第一单元「仪器配对」仪器与用途（学科内，Refs #6） | `feat/chemistry-issue-6-unit1-match` | `e1dd0b919` | clean | 缺证据 | 无三行证据。与 304 同改 apps/chemistry/lib/entry.dart 与 README.md，两者需先排序再 rebase（有冲突风险）。 |
| #302 | [数学][开发] 掌握规则文件 mastery-rules/math.json（F6，#3，Refs #92） | `feat/math-mastery-rules-f6` | `f856cc5ad` | clean | 缺证据 | 无 head / 命令 / 结果行。文件位于 services/data-platform/，按 #92 由学科提交，需数据平台审核；不在数学负责范围的常规合并路径内，请总监确认。 |
| #303 | [物理][开发] 第六章概念关「质量与密度」（Refs #5） | `feat/physics-issue-5-ch06-mass-density` | `b2dc48dc6` | clean | 缺证据 | 无三行证据。与其他物理 PR 同改 apps/physics/lib/entry.dart（同文件冲突风险）。 |
| #304 | feat(chemistry): 第一单元「下落选择」2★ 应用题（学科内，Refs #6） | `feat/chemistry-issue-6-drop-level2` | `f1abd0291` | clean | 缺证据 | 无三行证据。与 301 同改 apps/chemistry/lib/entry.dart 与 README.md（有冲突风险）。 |
| #306 | [物理][开发] 选择题关卡数据加载层，第二章概念关改为数据文件（0024，Refs #5） | `feat/physics-issue-5-data-loader` | `191123c5e` | clean | 缺证据 | 无三行证据。与其他物理 PR 同改 apps/physics/lib/entry.dart（同文件冲突风险）；改动 10 文件、删除 146 行。 |
| #307 | [英语][规划] 英语 WBS 进度表（#2，仅规划，待总监审核） | `docs/wbs-english` | `431d65bf6` | clean | 缺证据 | 纯文档（WBS 规划），无三行证据。 |
| #309 | [数学][规划] 数学 WBS 进度表（#3，仅规划，待总监审核） | `docs/wbs-math` | `3a12f132a` | clean | 缺证据 | 纯文档（WBS 规划），无三行证据。 |
| #310 | docs(planning): 语文 WBS 进度表（#4，仅规划） | `docs/wbs-chinese` | `5b49f8fbd` | clean | 缺证据 | 纯文档（WBS 规划），无三行证据。 |
| #311 | docs(physics): 物理 WBS 进度表（#5，仅规划，待总监审核） | `docs/wbs-physics` | `585bd4a98` | clean | 缺证据 | 纯文档（WBS 规划），无三行证据。 |
| #312 | [共通][规划] 共通与数据平台 WBS 进度表（#23、#92，仅规划） | `docs/wbs-shared` | `cff154dfb` | clean | 缺证据 | 纯文档（WBS 规划），无三行证据。 |
| #313 | docs(planning): 化学 WBS 进度表（规划草案，Refs #6） | `docs/wbs-chemistry` | `ab09dd5bb` | clean | 缺证据 | 纯文档（WBS 规划），无三行证据。 |
| #314 | docs(shared): 0022 题目模型与校验契约草案 v0.1（#23） | `feat/shared-question-model-23` | `5067e08d9` | clean | 缺证据 | 命令/结果写「无/不适用」，纯文档草案，无测试输出。若总监认定文档 PR 免测试，可直接按文档类处理；合并不等于定稿。 |
| #316 | [项目总监｜全项目｜#68] 定稿待审清单（待总监审核） | `docs/finalize-queue` | `53de7272a` | clean | 缺证据 | 纯文档，无三行证据。 |
| #317 | docs(planning): 游戏功能盘点核对表（#68，待总监审核） | `docs/inventory-verified` | `49b1fcd9c` | clean | 缺证据 | 纯文档，无三行证据。 |
| #318 | [项目总监｜全项目｜#68] 合并队列快照（待总监审核） | `docs/merge-queue` | `57075082c` | clean | 缺证据 | 合并队列快照（即本文件所在 PR，本轮已更新内容）；无三行证据，按文档类处理。 |
| #319 | docs(planning): 设计稿四维度预审意见（#68，待总监定稿） | `docs/design-prereview` | `d7d98f872` | clean | 缺证据 | 纯文档，无三行证据。 |
| #320 | [英语][开发] 埋点事件模型与本地待发布队列（#7，#269 认领） | `feat/english-analytics-events-7` | `b2fe01b09` | clean | 可合并 | head / 命令 / 结果三行齐全，analyze（No issues found）与 test（All tests passed，144 项）完整输出与 head sha 一致；GitHub 显示与 main 无冲突；与 321 无文件重叠。 |
| #321 | [英语][开发] 每日学习计划（#7，#68 认领） | `feat/english-daily-plan-7` | `981496c12` | clean | 可合并 | head / 命令 / 结果三行齐全，analyze（No issues found）与 test（All tests passed，148 项）完整输出与 head sha 一致；与 main 无冲突；与 320 无文件重叠。 |
| #322 | [共通][开发] 家长与学生登录凭证：口令哈希、规则与失败锁定（0019，Refs #23） | `feat/shared-parent-login-23` | `3dcae6843` | clean | 可合并 | head / 命令 / 结果三行齐全，窄范围 mvn test 完整输出（21 项，BUILD SUCCESS）与 head sha 一致。注：仅窄范围，全套件以 CI MySQL 为准（PR 已说明本地基线失败，与本 PR 无关）；合并不代表登录上线，法务复核仍须完成。 |

## 可合并（3）
- #320 英语埋点事件模型（#7）
- #321 英语每日学习计划（#7）
- #322 共通家长登录凭证（#23，窄范围测试）

## 缺证据（24）
按 0018 第三节，证据不通过的 PR 在 PR 下留言说明缺什么；本快照不代为留言。补证据的最小形式：三行 `head` / `命令` / `结果`，并附测试或命令的完整输出；纯文档写明「无代码变更」。

## 需总监关注（不影响可合并判定）
- 物理 #286、#296、#298、#303、#306 同改 `apps/physics/lib/entry.dart`，建议按顺序合并并逐个 rebase。
- 化学 #301、#304 同改 `apps/chemistry/lib/entry.dart` 与 `README.md`，需先排序。
- #290 与 main 无差异，疑似已合并或空分支。
- #302 位于 services/data-platform/，需确认归口。
- #314 与 #259 为设计/契约草案，合并不等于总监定稿（stage:design-final 仍待定稿）。
- #318 为本队列的既有快照 PR，本轮已在原分支覆盖更新，未另开新 PR，避免重复。

---
_本快照由项目总监（合并队列支线）生成，待总监审核。_
