# 合并队列快照（2026-12-03）

【项目总监｜全项目｜#68】

- 生成时间：2026-12-03（定时任务「合并队列支线」）
- 基准：origin/main `369206d`
- 依据：docs/decisions/0018 第一节（合并条件）与第二节（证据包格式）
- 本快照只做判断，不合并、不关闭任何 PR。合并由总监在 #68 确认后执行。

## 判定标准

逐个检查每个开放 PR：

1. PR 描述含三行证据：`head: <sha>`、`命令: ...`、`结果: ...`；
2. 附完整测试输出（analyze / test 的结果行与正文）；
3. 证据中的 sha 与 PR 当前 head 一致；
4. 与其他 PR 不冲突、不重复。

判定只用四个结论：

- **可合并**：三行证据齐全，sha 一致，完整输出齐全，无冲突。
- **缺证据**：三行或完整输出缺失，或证据对应旧 head。
- **有冲突**：与其他 PR 改动同一文件，合并一个后其余需 rebase。
- **与其他 PR 重复**：内容与其他 PR 重复。

补充说明：

- 文档类 PR 是否允许「命令、结果注明不适用」计入证据，尚待总监裁定（见 #318）。本快照按字面处理：有三行则记为「可合并（文档，待裁定）」，没有则记为「缺证据」。
- 多数代码 PR 的正文有完整 analyze / test 输出，但缺少标准的「命令:」「结果:」行。这是格式问题，补两行即可，正文证据本身不缺。这类 PR 在下表中记为「缺证据」，备注里写明「仅缺格式行」。
- GitHub 的 mergeable_state 对全部开放 PR 均显示 clean，但这只说明与当前 main 无冲突，不代表 PR 之间无冲突。下表的「有冲突」依据是文件级重叠。

## 汇总

- 可合并：4 个（代码 3 个：#323、#321、#302；文档 1 个：#314，待裁定）
- 缺证据：21 个
- 有冲突：3 个（#320、#304、#301）
- 与其他 PR 重复：2 个（#318、#324）

## 明细

| PR | 分支 | 当前 head | 三行证据 | 完整输出 | CI（head） | 判定 | 备注 |
|---|---|---|---|---|---|---|---|
| #323 | feat/english-acceptance-data-entry-7 | d7f5bdb | 有（head 行为分支名加短 sha，匹配） | 有（analyze 无问题；test 140 项） | Cloudflare Pages 通过 | **可合并** | 与 #320 同改 acceptance_page.dart，建议先合本 PR |
| #321 | feat/english-daily-plan-7 | 981496c | 有 | 有（analyze 无问题；test 148 项） | Cloudflare Pages 通过 | **可合并** | 无文件重叠 |
| #302 | feat/math-mastery-rules-f6 | f856cc5 | 有（补充证据节） | 有（MasteryRuleTest 28 项通过；LOADED OK） | mvn test（MySQL 8.0）通过 | **可合并** | 改动在 services/data-platform，按 #92 裁定由学科提交 |
| #314 | feat/shared-question-model-23 | 5067e08 | 有（命令：无；结果：不适用） | 不适用（文档） | Cloudflare Pages 通过 | **可合并（文档，待裁定）** | 依赖 #318 对「不适用」的裁定 |
| #322 | feat/shared-parent-login-23 | 3dcae68 | 有 | 缺：仅窄范围测试（21 项），未附完整输出 | Cloudflare Pages 通过，无 identity 测试项 | 缺证据 | 本地 identity 既有测试因无 MySQL 失败；CI 未覆盖本 head 的 identity 测试 |
| #320 | feat/english-analytics-events-7 | b2fe01b | 有 | 有（analyze 无问题；test 144 项） | Cloudflare Pages 通过 | **有冲突** | 与 #323 同改 apps/english/lib/ui/acceptance_page.dart；#318 已注明二选一 |
| #319 | docs/design-prereview | 0c8fd1e | 无 | 不适用 | Cloudflare Pages 通过 | 缺证据 | 文档类，无三行 |
| #318 | docs/merge-queue | 1eb641c | 无 | 不适用 | Cloudflare Pages 通过 | **与其他 PR 重复** | 与 #324 同为合并队列快照 |
| #317 | docs/inventory-verified | 3f33737 | 无 | 不适用 | Cloudflare Pages 通过 | 缺证据 | 文档类，正文为十余次重复复核，无三行 |
| #316 | docs/finalize-queue | e408018 | 无 | 不适用 | Cloudflare Pages 通过 | 缺证据 | 文档类，无三行 |
| #313 | docs/wbs-chemistry | 521888e | 无 | 不适用 | Cloudflare Pages 通过 | 缺证据 | 文档类，无三行 |
| #312 | docs/wbs-shared | 2b2be10 | 无 | 不适用 | Cloudflare Pages 通过 | 缺证据 | 文档类，无三行 |
| #311 | docs/wbs-physics | 52e714f | 无 | 不适用 | Cloudflare Pages 通过 | 缺证据 | 文档类，无三行；修订记录中的 head 为旧值 |
| #310 | docs/wbs-chinese | 5b49f8f | 无 | 不适用 | Cloudflare Pages 通过 | 缺证据 | 文档类，无三行 |
| #309 | docs/wbs-math | ff8dc7b | 最新修订（修订 6）有 head，缺「命令:」「结果:」 | 不适用 | Cloudflare Pages 通过 | 缺证据 | 文档类；前几次修订的 head 已过期 |
| #307 | docs/wbs-english | 715170f | 无 | 不适用 | Cloudflare Pages 通过 | 缺证据 | 文档类，无三行 |
| #306 | feat/physics-issue-5-data-loader | 191123c | 缺「命令:」「结果:」 | 有（analyze 无问题，test 正文） | Cloudflare Pages 通过 | 缺证据 | 仅缺格式行；与物理 entry.dart 叠加 |
| #304 | feat/chemistry-issue-6-drop-level2 | f1abd02 | 缺「命令:」「结果:」 | 有（analyze、test 正文） | Cloudflare Pages 通过 | **有冲突** | 与 #301 同改 apps/chemistry/lib/entry.dart、README.md；仅缺格式行 |
| #303 | feat/physics-issue-5-ch06-mass-density | b2dc48d | 缺「命令:」「结果:」 | 有（analyze、test 正文） | Cloudflare Pages 通过 | 缺证据 | 仅缺格式行；与物理 entry.dart 叠加 |
| #301 | feat/chemistry-issue-6-unit1-match | e1dd0b9 | 缺「命令:」「结果:」 | 有（analyze 无问题；test 91 项） | Cloudflare Pages 通过 | **有冲突** | 与 #304 同改 entry.dart、README.md；仅缺格式行 |
| #300 | feat/chemistry-issue-6-guide-safety | 8320780 | 缺「命令:」「结果:」 | 有（analyze、test 83 项） | Cloudflare Pages 通过 | 缺证据 | 仅缺格式行 |
| #299 | feat/chemistry-issue-6-unit2-level1-6q | 33f0547 | 缺「命令:」「结果:」 | 有（analyze、test 82 项） | Cloudflare Pages 通过 | 缺证据 | 仅缺格式行 |
| #298 | feat/physics-issue-5-ch05-lens-concept | 7a222df | 缺「命令:」「结果:」 | 有（analyze、test 68 项） | Cloudflare Pages 通过 | 缺证据 | 仅缺格式行；与物理 entry.dart 叠加 |
| #296 | feat/physics-issue-5-ch03-temperature | 9fd5074 | 缺「命令:」「结果:」 | 有（analyze、test 68 项） | Cloudflare Pages 通过 | 缺证据 | 仅缺格式行；与物理 entry.dart 叠加 |
| #290 | feat/physics-issue-5-ch02-sound-use | b283621 | 证据对应旧 head f8357c4 | 证据为旧 head 的输出 | Cloudflare Pages 通过 | 缺证据 | changed_files = 0，PR 自述「建议关闭」；不合并，由总监决定是否关闭 |
| #289 | feat/chemistry-issue-6-unit3-design | cf4908d | 无 | 不适用（仅 Markdown） | Cloudflare Pages 通过 | 缺证据 | 设计草案，正文无 sha 与三行 |
| #286 | feat/physics-issue-5-f12-stacked | bd9e5d5 | 缺「命令:」「结果:」 | 有（analyze 无问题；test 正文） | Cloudflare Pages 通过 | 缺证据 | 仅缺格式行；与物理 entry.dart 叠加 |
| #259 | design/math-unit02-guide | 8357a67 | 无（仅 head 行） | 不适用 | Cloudflare Pages 通过 | 缺证据 | 设计草稿，无三行 |
| #325 | docs/planning-schedule-draft | 56de6fc | 无 | 不适用 | Cloudflare Pages 通过 | 缺证据 | 第一单元进度计划草案，正文无三行 |
| #324 | docs/merge-queue-2026-12-03 | 24824cb | 无 | 不适用 | Cloudflare Pages 通过 | **与其他 PR 重复** | 与 #318 重复，建议保留一个 |

## 文件级重叠（用于判断冲突）

- `apps/english/lib/ui/acceptance_page.dart`：#323、#320
- `apps/chemistry/lib/entry.dart`、`apps/chemistry/README.md`：#304、#301
- `apps/physics/lib/entry.dart`：#306、#303、#298、#296、#286

## 建议的合并顺序（仅供总监参考，不执行）

1. 直接可合并：#323、#321、#302。
2. 文档：#314 待 #318 裁定「不适用」计入后合并。
3. 英语：#323 合并后，#320 rebase 再判定。
4. 化学：#304 与 #301 只能先合一个，另一个 rebase 后再判定。
5. 物理：五个 PR 都改 entry.dart，建议按章节顺序逐个合并、逐个 rebase。
6. 重复与关闭：#318 与 #324 保留一个；#290 由总监决定是否关闭。

## 需要总监裁定的事项

- 文档类 PR 的「命令、结果注明不适用」是否计入证据（同 #318）。
- 大量代码 PR 缺少「命令:」「结果:」格式行。是否要求补行后才合并，还是接受正文中的完整输出。
