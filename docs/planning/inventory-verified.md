# 游戏功能盘点核对表（2026-12-03，项目总监核对支线）

依据：docs/architecture/game-feature-inventory.md（2026-12-02 盘点，原文未改动）。
方法：逐条读取 origin/main 代码（apps/*、packages/shared、services/identity）、相关 PR 的状态、审核意见与文件差异，以及 docs/decisions/0024 与 docs/product/physics.md。
本表是核对，不是验收；验收以总监按 stage:acceptance 执行为准。

## 结论标记

- 完成：代码或文档存在，判题或数据流已接入界面，且与设计一致。
- 部分完成：存在一部分，但缺少判题、接入或某个关键环节。
- 未完成：代码或 PR 中没有对应内容。
- 无法判定：依据不足，需学科或总监确认。

盘点原表中状态为「有」「在审」「未核实」的行共 35 行（化学「学习进度页、向导台词、3★ 复习」一行拆为 3 项，共 37 项）。盘点原表中「框架玩法」一行状态为「部分」，不在本次核对的三种状态之内，单列核对，不计入合计。

## 核对汇总

| 类别 | 项数 | 完成 | 部分完成 | 未完成 | 在审待合并 | 无法判定 |
|---|---|---|---|---|---|---|
| 英语 | 7 | 4 | 3 | 0 | 0 | 0 |
| 数学 | 3 | 2 | 1 | 0 | 0 | 0 |
| 语文 | 5 | 5 | 0 | 0 | 0 | 0 |
| 物理 | 9 | 5 | 1 | 3 | 0 | 0 |
| 化学 | 10 | 6 | 3 | 0 | 1 | 0 |
| 共通 | 3 | 3 | 0 | 0 | 0 | 0 |
| 合计（不含框架） | 37 | 25 | 8 | 3 | 1 | 0 |
| 框架（单列，原状态「部分」） | 1 | 0 | 1 | 0 | 0 | 0 |

注：「未完成」包括：物理「第三至五章概念关」（#296、#298 最近审核不通过，#297 已关闭未合并）、「第二章应用关」（#290 内容已撤回，相对 main 无差异）、「第一章应用关」（不存在）。「在审待合并」为化学「第一单元仪器配对」（#301，最新审核 2026-12-02 17:48 通过，head e1dd0b9，mergeable_state clean，尚未合并）。「完成」中的化学「第一、二单元 2★/3★ 内容」与物理「第二章概念关」，其内容形式仍违反或待按 0024 数据化，见下文问题 9、10、15。

## 需要总监注意的问题

1. **盘点表中状态过期（已合并的 PR 仍标「在审」「在途」）**：#254、#262、#265、#282、#280、#284、#291、#292、#288、#271、#253、#229、#240、#239 均已合并；#211 已关闭被 #239 替代。盘点表的状态需要更新。（第十七次复核补充：#320（英语埋点）、#321（英语每日学习计划）、#322（共通登录凭证）、#323（英语验收入口）亦已合并。）
2. **英语「框架玩法」的说明不准确**：盘点称英语与语文使用共通框架，但 apps/english 中没有任何文件引用 packages/shared/lib/game_kit。只有语文（16 个文件，含测试）引用。game_kit.dart 自身注明「只定义接口，不含实现」。
3. **物理第一章应用关不存在**：apps/physics 中没有对应页面，entry.dart 也没有入口。docs/product/physics.md 第 2.2 节规定每章有应用关，但第 6.2、6.4 节对第一章的映射只列了「P1–P4、速度挑战、数据判读」，没有明确的第一章应用关。需要物理学科确认：第一章是否需要应用关，或其内容是否由 P1–P4 覆盖。
4. **多个在审 PR 被审核不通过，原因多为 0024 第 1 条（按章内容代码）**（#301 已修正并通过，见下）：
   - #296（第三章概念关）、#298（第五章概念关）：审核第 4 项不通过，题目以 Dart 常量写入。
   - #301（化学第一单元仪器配对）：2026-12-02 14:48 审核（head 0d6c0dc）不通过，题目常量违反 0024；此后改为 apps/chemistry/assets/data/unit1_match.json，17:48 审核（head e1dd0b9）通过，待合并。
   - #290（物理第二章应用关）：题目常量已撤回（b283621），该 PR 相对 main 的差异为空。
   - #297（第四章概念关）：已关闭未合并。
5. **化学 3★ 复习未真正生效**：
   - apps/chemistry/lib/config.dart 第 3 行 chemistryReviewInterval = null，按 #291 设计，间隔未配置时 3★ 关闭。
   - ChemistryScoring.recordReview（lib/scoring/chemistry_scoring.dart 第 82 行）在 lib 中没有调用方，练习流程不会记录「复习通过」，因此 3★ 在现有界面下无法达到。
   - 复习题选取（lib/scoring/review_selection.dart）只被测试使用。
6. **英语间隔复习只有领域逻辑**：apps/english/lib/domain/spaced_review.dart 的 planDailyReview 与 ReviewSchedule 只被 test/spaced_review_test.dart 调用，没有接入界面或数据流。
7. **英语第 2、3 单元知识点清单为草稿**：apps/english/lib/domain/knowledge_points.dart 文件头注明「validation 为 not_checked，核对完成前不得发布」，入口已接入地图。
8. **数学第 2 岛解锁门槛为占位值**：apps/math/lib/unlock/island_unlock.dart 注明「后台配置的占位值」，第 2 岛需要等级 2。
9. **化学第一、二单元 2★/3★ 内容仍是 Dart 常量**：chemistry_unit1_level2/3、chemistry_unit2_level2/3 等文件违反 0024 第 1 条，应数据化（0024 已注明「已有代码，接受合并，但不作为后续单元的模板」）。
10. **物理第二章概念关同样为 Dart 常量**：ch02_sound_concept_questions.dart。0024 注明已有代码接受合并，但需数据化。
11. **PR #296 审核时的 head 已变动**：审核记录 head 为 c36a498，当前 head 为 9fd50744（合并 main 的提交）。第 4 项问题仍然存在，但审核记录与当前 head 不再对应，下一轮审核需要重新对齐 head。
12. **物理入口未按闯关顺序拦截第二章概念关与章 Boss**（新增，本次复核）：apps/physics/lib/entry.dart 第 98 行（第二章概念关）与第 105 行（章 Boss）附近（第十七次复核更正行号），「第二章 概念关」与「第一章 章 Boss」两个按钮没有 `_progress.isUnlocked` 判断，始终可以进入；而 P2–P4 按钮受 `isUnlocked` 约束。是否允许跳过 P1–P4 直接进入，需物理学科或总监确认（physics.md 第 7 节写明闯关顺序为 P1→P2→P3→P4）。
13. **0024 第 5 条与在途物理 PR**（新增，本次复核）：0024 规定「数据化完成前，物理第二章起的新切片暂缓开发」。在途 PR 中 #290（应用关，相对 main 无差异）、#296（第三章）、#298（第五章）为新切片；#286（第二章音调观测关，F12）也属于第二章起的新切片，虽然 0024 第 4 条允许玩法机制写代码，但仍受第 5 条约束。是否暂缓或关闭，需总监决定（中事，建议标 needs-decision）。
14. **英语 90% 门槛常量未被使用**（新增，本次复核，小问题）：apps/english/lib/domain/unit_acceptance.dart 第 7 行的 `acceptancePassRate = 0.9` 在 apps/english/lib 与 test 中没有引用；实际通过判定为第 52 行 `correct * 10 >= total * 9`（整数运算，门槛 90% 正确）。功能正确，但修改常量不会改变行为，建议合并为同一处定义。

15. **0025 冻结条款未反映在盘点与核对中**（新增，本次复核）：docs/decisions/0025（2026-12-03）第 1 条规定第二单元及以后只允许数据导入；第 3 条要求物理、化学先完成 0024 数据化；第 6 条冻结第二单元及以后的现有代码（化学第二单元 E1–E4 与 2★/3★ 内容、物理第二至五章概念关相关 PR）暂停新增，已合并部分不回退。据此：
   - 化学 E1–E4 属 docs/product/chemistry.md 第 4 节「第二单元 空气和氧气」首个切片。已合并，不回退；此后的新增暂停。盘点表未标注这一点。
   - 物理 #296、#298（第三、五章概念关，在审）与 #290（第二章应用关）属冻结范围。#286（第二章音调观测关，open）同属第二章起的新切片，0024 第 5 条已暂缓。
   - 英语 Unit 2、3 知识点清单与入口（#265 已合并）属第二单元代码；#190 继续推进是否在冻结范围内，需总监决定。数学第 2 岛入口（#284 已合并）同理，其依据为 #68 2026-12-01 定稿。
   - 0024 数据化尚未完成：化学第一、二单元内容与物理第二章概念关仍为 Dart 常量。
   需总监决定：#190 与 #286 是否暂停；化学 E1–E4 与物理第二章概念关的数据化排期。

16. **英语补救练习不判题**（第五次复核新增）：apps/english/lib/ui/remediation_page.dart 第 120 行只记录所选选项，第 127–133 行选中即可前进，第 46–47 行与第 131 行 `_complete()` 无条件清除补救标记。学生选错也能「完成补救」，补救练习没有起到补救作用。判题与清除条件属英语学科范围；若改变学习路径（例如答错需重练），按决定分级为中事，需总监决定。
17. **数学经验与等级仅会话内、第一单元题量 6 题**（第五次复核新增）：apps/math/lib/entry.dart 第 47 行注释「仅本次会话内累计，持久化待数据平台接入」，刷新即归零，等级解锁（第 2 岛）因此无法在真实使用中生效。apps/math/assets/data/math-g3-unit01-items.json 仅 6 道题（items: 6），盘点「有」未说明题量，需数学确认是否满足第一单元游戏量。
18. **化学设计与代码不一致**（第六次复核新增）：E4 在 docs/product/chemistry.md 第 16、87 行写「首版不做」，#262 已合并实现；E3 设计要求「选择检验方法，预测现象，再看真实结果」（第 85 行），`quiz_page.dart:119` 只显示解释，未见结果环节；E2 设计表（第 84 行）仍写「框架：拖拽搭建」，与 #197 决定的学科内选择不一致。需总监决定：保留 E4 并修订设计，或回滚；E3 补充结果环节；E2 同步设计文档。
19. **英语与数学第一单元的核对状态**（第六次复核新增）：`apps/english/assets/data/index.json` 中 Unit 1 的 `validation` 为 `failed: 见 #44 待核对`，当前界面标注为内部试玩；数学第一单元题目注明「未经数学复核」（`apps/math/lib/main.dart:2`）。两者在上线前的核对状态需总监确认。

20. **第一章「速度挑战、数据判读」未列入盘点，代码中也没有**（第九次复核新增）：docs/product/physics.md 第 6.2 节（第 145 行）把第一章关卡列为「P1–P4、速度挑战、数据判读」。盘点「物理」表与 apps/physics/lib 均无这两项（检索「速度挑战」「数据判读」无结果）。第一章是否包含这两项需物理确认；若包含，应在盘点中补列为「未做」，并与问题 3 的应用关一并确认第一章的完整关卡清单。
21. **物理没有数据加载层，第一章题目全部为 Dart 常量**（第九次复核新增）：apps/physics 中没有 assets 目录与加载代码。题目分别写在 first_slice_questions.dart、p2_speed_questions.dart、p3_uniform_questions.dart、p4_frame_questions.dart、ch01_boss_questions.dart（12 题）与 ch02_sound_concept_questions.dart。0025 第 3 条规定物理、化学须先完成 0024 数据化，才能做第一单元的数据替换验收。这一前置条件目前对物理未满足，问题 9、10 只提到了化学与第二章。
22. **第一章 Boss 通过不解锁下一章**（第九次复核新增）：docs/product/physics.md 第 2.2 节（第 44 行）规定 Boss「通过后解锁下一章」。apps/physics/lib/entry.dart 中「第二章 概念关」与「第一章 章 Boss」两个按钮（第 96–106 行）均无解锁判断；Boss 通过结果（ch01_boss_page.dart:51）只在本页展示，没有回传入口页的进度。与问题 12 不同：问题 12 是 P1–P4 之外的按钮可跳过，本条是 Boss 缺少章间解锁。需物理或总监确认 Boss 是否为章末门槛。
23. **共通身份服务的现状未列入盘点**（第九次复核新增）：services/identity 已有家长建档、学生绑定与解绑、席位查询、权益设置接口（IdentityController.java，/api/identity/parents、/parents/{id}/students、/seats、/entitlement），并校验学生登录名格式（IdentityService.java:58–60）。没有口令、登录、会话或家长实名核验接口，因此盘点中「家长与学生登录开发 未做」属实。短信桩 LocalLogSmsSender 未被 services/identity/src/main 中的任何接口调用。盘点的共通表应补列身份服务，避免总监把「共通」误读为已有登录能力。（第十七次复核更正：#322 已合并，口令哈希 PasswordHasher.java、规则 CredentialRules.java 与失败锁定 LoginLockout.java 仅有类与单测，未接入 IdentityService 或 IdentityController，仍无登录接口。）

24. **物理 P2 结算的「应用」文案易被误读为应用关**（第十次复核新增）：apps/physics/lib/p2_speed_page.dart:127 调用 `settlementText(kind: MasteryKind.application)`，显示「达到 2★（应用）」。这是 P2 速度关的 2★ 星级判定（mastery_settlement.dart:31、48），不是 docs/product/physics.md 第 2.2 节规定的独立应用关；应用关入口不存在。本表据此将「第一章应用关」仍判为未完成，汇总时请勿把 P2 的 2★ 文案当作应用关已存在。
25. **在途数据化与第二单元新增 PR，main 尚未体现**（第十一次复核新增）：#306（物理，open，head 191123c，10 个文件）把第二章概念关改为数据文件，是问题 10、21 的数据化步骤，合并前 main 仍为 Dart 常量。#304（化学第一单元下落选择 2★ 应用题，open）属第一单元，0025 第 6 条不冻结。#299（化学第二单元 1★ 补足题目，open）与 #303（物理第六章概念关，open）属 0025 第 6 条冻结范围内的新增，需总监决定是否暂停。盘点表未列这些在途项，不影响上表结论（上表只依据 main）。

26. **盘点的「未做」行与新开放 PR 不一致，且 #269 引用有误**（第十二次复核新增）：盘点原表「英语 每日学习计划 未做 #269 待认领」「埋点 未做 #269 待认领」，以及「共通 家长与学生登录开发 未做」。核对时 origin 上新增开放 PR：#321（英语每日学习计划，head feat/english-daily-plan-7，3 个文件）、#320（英语埋点事件模型与本地待发布队列，head feat/english-analytics-events-7，7 个文件）、#322（家长与学生登录凭证：口令哈希、规则与失败锁定，0019，head feat/shared-parent-login-23，6 个文件）。三者均未合并，本表仍按 main 判为「未做」。另：盘点引用的 #269 实为「【总监】剩余工作盘点与并行开发计划」（open issue），不是英语待认领任务；「#269 待认领」应改为以 #320、#321 的认领为准。另有 #323（英语单元验收入口改为按数据读取，head feat/english-acceptance-data-entry-7，15 个文件）改动英语验收入口，与本表「单元验收与 90% 门槛」「Unit 2、3 知识点清单与入口」两行相关，合并前两行结论不变。需总监确认 #323 的范围与 0025 的关系。（第十七次复核更正：上文「三者均未合并」已过期。#320、#321、#322 已于 main 合并，#323 亦已合并；英语埋点与每日学习计划在 main 中已有代码，盘点「未做」行需更新。）

27. **化学第一单元数据化在途（#327，第十三次复核新增）**：#327（feat(chemistry): 第一单元题目数据化，0024 第 3 条，open，head c7992bb，15 个文件，PR 内记录 flutter analyze 无问题、test 81 项通过）把 1★–3★ 共 36 题从 Dart 常量迁入 apps/chemistry/assets/data/chemistry_unit1_questions.json，并删除 chemistry_unit1_content.dart、chemistry_unit1_level2_content.dart、chemistry_unit1_level3_content.dart。合并前 main 仍为 Dart 常量，本表按 main 判定。「下落选择」题目（chemistry_unit1_drop_content.dart）仍为常量，PR 称待 #304 合并后迁移。#327 与 #301 同时改动 lib/entry.dart 与 pubspec.yaml，PR 建议先合 #301；第二单元仍为常量，0025 第 6 条冻结，不在本 PR 范围内。题目状态为 pending-human-review，上线前需真人审核与法务复核。

28. **化学学习进度页与数学、物理一样只保留会话内进度（第十三次复核，判级调整）**：apps/chemistry/lib/slices/progress_page.dart 第 5–6 行注释写明「进度只保留在本次打开期间；持久化依赖数据平台发布（#92）」，ChemistryScoring 为内存对象（chemistry_scoring.dart:13）。原表标「完成」，本次改为「部分完成」，与数学「等级」（问题 17）、物理「徽章」（核对表 第一章徽章行）的判级一致。汇总表由化学 7/2 调为 6/3，合计由 26/7 调为 25/8。
29. **语文「字与拼音配对」内容尚未逐字核对（第十五次复核新增，不改变判级）**：apps/chinese/assets/data/chinese-unit1.json 的 note 字段写明「拼音与偏旁未逐字对照原书核对，上线前核对」。判题（domain/match_session.dart:66–77）与界面接线无误，但题目数据的拼音与偏旁仍待核对，上线前须完成。本项不改变「字与拼音配对」「偏旁选字」的「完成」判定，只作为上线前待办。

## 逐项核对

### 框架

| 功能 | 原状态 | 核对结论 | 依据 |
|---|---|---|---|
| 框架玩法（配对、下落选择、出牌、猜测） | 部分 | 部分完成 | packages/shared/lib/game_kit/game_kit.dart 只定义接口（文件头注明「不含实现」）。仅 apps/chinese 引用（16 个文件）。英语、数学、物理、化学均未引用，英语有自己的实现（见下）。 |

### 英语

| 功能 | 原状态 | 核对结论 | 依据 |
|---|---|---|---|
| 练习引擎与题型（下落、配对、猜测、UNO） | 有 | 完成 | 下落：ui/falling_game_page.dart:126 调用 domain/falling_round.dart:56 hit()；配对：ui/match_game_page.dart:51-55 调用 MatchGame.flip；UNO：ui/word_uno_page.dart:57,69 调用 WordUno.play（domain/word_uno.dart:93）；猜测：ui/guess_game_page.dart:48,57 调用 TwentyQuestions.ask/guess（domain/twenty_questions.dart:51,62）。 |
| 单元地图与关卡 | 有 | 完成 | ui/unit_map_page.dart、ui/level_page.dart；首关受验收门槛约束（unit_map_page.dart:108-110）。 |
| 单元验收与 90% 门槛 | 有 | 完成 | 通过判定 domain/unit_acceptance.dart:52（`correct * 10 >= total * 9`）；ui/acceptance_page.dart:111 调用 grade，:119 markAcceptancePassed()。注：同文件第 7 行的 acceptancePassRate 常量未被引用，见问题 14。 |
| 补救练习 | 有 | **部分完成（不判题）** | ui/remediation_page.dart:120 作答只记录所选选项（`_answers[q.id] = i`），不与正确答案比较；选中任一选项即可进入下一题（:127–133）；末题调用 `_complete()`（:131，定义于 :46–47）即清除补救标记，学生不必答对。test/remediation_page_test.dart:70–75 断言选中任一选项后「下一题」即可点击，测试也按不判题编写。入口：ui/acceptance_page.dart:128、308。见问题 16。 |
| 间隔复习 | 有（已合并） | **部分完成** | domain/spaced_review.dart 中的调度逻辑完整，但只被 test/spaced_review_test.dart 调用，没有界面或数据流接入。 |
| 解锁下一单元首关（#254，已合并） | 在审 | 完成 | ui/unit_list_page.dart:23-27 首关按上一单元 acceptancePassed 锁定；domain/progress.dart:237；ui/acceptance_page.dart:119 写入；test/acceptance_unlock_test.dart。盘点状态过期。 |
| Unit 2、3 知识点清单与验收入口（#265 已合并，#190 继续） | 在审 | **部分完成** | 清单由 assets/data/unit2.json、unit3.json 经 domain/unit_loader.dart:97–98 读取（#323 已合并，清单已移出 knowledge_points.dart）；unit2/3.json 的 validation 为 not_checked；验收入口 ui/unit_map_page.dart:119–135。内容核对未完成。 |

### 数学

| 功能 | 原状态 | 核对结论 | 依据 |
|---|---|---|---|
| 第一单元游戏（unit01） | 有 | 完成 | unit01/judge.dart:28-31 judgeChoice（所选必须为选项且等于答案）；unit01/unit01_page.dart:34 调用，:84 作答按钮。 |
| 等级解锁与第 2 岛入口（#284，已合并） | 在审 | **部分完成** | unlock/island_unlock.dart（IslandUnlockTable）；entry.dart:51-68 解锁提示；unlock/island_entry_page.dart 入口页。门槛为占位值（entry.dart:50，见问题 8）。经验与等级仅本次会话内累计，持久化待数据平台接入（entry.dart:47 注释），重开即归零，见问题 17。盘点状态过期。 |
| 向导 | 有 | 完成 | unit01/unit01_page.dart:75 向导开场（guide-opening）；答错时显示 judge.dart 的 hint（unit01_page.dart:41）。 |

### 语文

| 功能 | 原状态 | 核对结论 | 依据 |
|---|---|---|---|
| 字与拼音配对 | 有 | 完成 | domain/match_session.dart:66-77 判定；ui/match_page.dart:40 调用。 |
| 偏旁选字 | 有 | 完成 | domain/radical_pick_session.dart:87-97；ui/radical_pick_page.dart:36 调用。 |
| 句中选词填空 | 有 | 完成 | domain/sentence_fill_session.dart:94-104；ui/sentence_fill_page.dart:40 调用。 |
| 阅读选择题 | 有 | 完成 | domain/reading_session.dart:64-89 pick()；ui/reading_page.dart:41 调用。题量仅 3 题（assets/data/chinese-unit1.json 的 stepD_reading）。 |
| 举一反三选词迁移（#292，已合并） | 在审 | 完成 | PR #292 在 sentence_fill_adapter.dart、entry.dart、chinese-unit1.json 中加入迁移题（transferFills），与句中选词填空共用会话与界面。盘点状态过期。 |

### 物理

| 功能 | 原状态 | 核对结论 | 依据 |
|---|---|---|---|
| 第一章 P1 刻度尺读数（首关） | 有 | 完成 | first_slice_questions.dart:30-37 judgeQuestion（isCorrectRulerLength，core/readings.dart）；main.dart:46-55 _submit 判题。 |
| 第一章 P2–P4 | 有 | 完成 | core/speed_answer.dart judgeSpeedAnswer（数值与单位，允许误差 2%）；p2_speed_page.dart:33-39 判题；p3_uniform_page.dart:31,60 判题；p4_frame_page.dart:30,59 判题。 |
| 第一章章 Boss 与补救 | 有 | 完成（玩法）；章间解锁未接入，见问题 22 | ch01_boss_logic.dart（BossAttempt，通过门槛 6 点伤害）；ch01_boss_page.dart:42 answer()，:65 remediationFor()。 |
| 第一章徽章预览、闯关顺序（#288，已合并） | 有 | **部分完成（进度不持久，第八次复核）** | core/slice_progress.dart:19 isUnlocked、:27 badgeEarned；entry.dart 按顺序锁定。徽章为本地预览（文案「尚未上报」）。 |
| 灯灯引导（#271，已合并） | 有 | 完成（范围：仅 P1 首关） | main.dart:95 _introDismissed（首关开场引导）；test/p1_intro_test.dart。P2–P4 无引导，与 docs/product/physics.md 第 7.1 节「首关」草图一致。 |
| 第二章概念关 | 有 | 完成（判题有效，内容待数据化） | ch02_sound_concept_page.dart:30、59 判题；ch02_sound_concept_questions.dart 为 Dart 常量，按 0024 第 1 条应数据化。 |
| 第三至五章概念关（#296、#297、#298） | 在审 | **未完成（待修改）** | #297 已关闭未合并（审核第 4 项不通过，0024）。#296 审核不通过（第 4 项，0024，题目常量在 ch03_temperature_questions.dart）。#298 审核不通过（第 4 项，0024，题目常量在 ch05_lens_concept_questions.dart）。三者的文件均只在 PR 分支中存在（#296 分支 feat/physics-issue-5-ch03-temperature，#298 分支 feat/physics-issue-5-ch05-lens-concept），main 中没有 ch03_temperature_questions.dart 与 ch05_lens_concept_questions.dart（第七次复核确认）。判题代码为 PR 分支中的 ch05_lens_concept_page.dart:30、59。 |
| 第二章应用关（#290） | 在审 | **未完成** | PR #290 的首个提交 525bad2 加入题目常量，审核第 4 项不通过；提交 b283621 撤回了该常量（依据 0024）。当前相对 main 的文件差异为空（compare: files = 0），PR 没有可合并内容。 |
| 第一章应用关 | 未核实 | **未完成**（代码中不存在；设计需物理确认） | apps/physics/lib 中没有应用关页面，entry.dart 没有入口。docs/product/physics.md 第 2.1 节（第 34 行）规定每次游玩依次为「概念关 → 观测关 → 应用关」，第 2.2 节（第 42 行）规定「应用关」为每章结构；但第 6.2、6.4 节对第一章只列「P1–P4、速度挑战、数据判读」，未列应用关，两节之间不一致。见问题 3。 |

### 化学

| 功能 | 原状态 | 核对结论 | 依据 |
|---|---|---|---|
| 第一单元下落选择 | 有 | 完成 | slices/u1_drop_select/u1_drop_select_page.dart:40 q.isCorrect(option)；content/question.dart:30。 |
| 第一单元仪器配对（#301） | 在审 | **在审，编码审核已通过，待合并** | 全部代码仅在 PR #301 分支 feat/chemistry-issue-6-unit1-match 中，origin/main 的 apps/chemistry 下尚无 match 相关文件（第七次复核确认）。分支中：玩法代码 apps/chemistry/lib/slices/u1_match/u1_match_page.dart 判定配对；题目为 apps/chemistry/assets/data/unit1_match.json；chemistry_unit1_match_content.dart 只含解析与加载，不含题目常量；测试 test/u1_match_test.dart。PR #301 最新审核 2026-12-02 17:48 结论通过（head e1dd0b9，与当前 head 一致）。盘点原表状态「在审」仍成立。 |
| 第一、二单元 2★/3★ 内容 | 有 | 完成（内容形式违反 0024） | content/chemistry_unit1_level2/3_content.dart、chemistry_unit2_level2/3_content.dart 等。0024 注明已有代码接受合并，但需数据化。 第一单元 1★–3★ 已由在途 #327 迁入数据文件（见问题 27）。 |
| E1 收集方法选择 | 有 | 完成 | slices/e1_collect_method/e1_page.dart 使用 QuizPage；quiz_page.dart:48 q.isCorrect。 |
| E2 过氧化氢制氧 | 有 | 完成（第一版为选择题） | slices/e2_h2o2_oxygen/e2_page.dart 使用 QuizPage；文件头注明拖拽组装待框架第二批，第一版为学科内选择与预测（#197）。 |
| E3 带火星木条检验 | 有 | **部分完成（缺「真实结果」环节）** | slices/e3_oxygen_test/e3_page.dart 使用 QuizPage（e3Questions）；判题 quiz_page.dart:48。作答后 quiz_page.dart:115–118 显示对错、正确答案与 `q.explanation`，但没有 docs/product/chemistry.md §4 表要求的「预测后看真实结果」展示（问题 18） |
| E4 木炭、铁丝燃烧（#262，已合并） | 有（在途） | 完成（与设计冲突，见问题 18） | slices/e4_charcoal_iron/e4_page.dart 使用 QuizPage（e4Questions，安全提示 e4SafetyNotice）。盘点「在途」已过期。但 docs/product/chemistry.md 第 16、87 行写明 E4「首版不做」，与已合并代码不一致 |
| 学习进度页（#282，已合并） | 有 | **部分完成**（第十三次复核，见问题 28） | slices/progress_page.dart 只读展示 scoring.isMastered；第 3 级在 reviewInterval 为空时显示「尚未启用」（progress_page.dart:80）。进度只保留在本次打开期间（progress_page.dart:5–6 注释；ChemistryScoring 为内存对象，chemistry_scoring.dart:13），持久化依赖 #92。 |
| 向导台词（#280，已合并） | 有 | 完成 | content/chemistry_guide.dart guideOpeningLine；quiz_page.dart:15 与 u1_drop_select_page.dart:87 显示。 |
| 3★ 间隔复习（#291，已合并） | 有 | **部分完成** | scoring/chemistry_scoring.dart:82 recordReview 有判定逻辑（含间隔与答对条件），单测在 test/chemistry_scoring_test.dart。但：(a) config.dart:3 chemistryReviewInterval = null，3★ 关闭；(b) recordReview 在 lib 中无调用方；(c) scoring/review_selection.dart 的复习题选取只被测试使用。见问题 5。 |

### 共通

| 功能 | 原状态 | 核对结论 | 依据 |
|---|---|---|---|
| 家长登录设计（#253，0019） | 有 | 完成（设计） | docs/decisions/0019-parent-login-password-2026-12-02.md；docs/architecture/shared/identity.md。 |
| 学生登录草案、短信桩（#229、#240，未启用） | 有（未启用） | 完成（草案与桩） | #229 为 docs/architecture/shared/identity.md 第 8 节草案（学生 login 接口，未启用）。#240 在 services/identity/src/main/java/jidoraku/lelexue/identity/ 中有 SmsSender.java、LocalLogSmsSender.java 及测试。 |
| hub 登记（#211 被 #239 替代，#239 已合并） | 有 | 完成 | apps/hub/lib/registry.dart:36-56 登记英语、数学、语文、物理、化学五个学科入口。 |
| 身份服务（services/identity，盘点未列，补充，不计入合计） | 未列 | 部分完成（账号与席位接口已有；口令哈希、规则与失败锁定仅有类与单测，未接入服务，登录未做） | services/identity/src/main/java/jidoraku/lelexue/identity/IdentityController.java（/api/identity/…）；IdentityService.java:58–60；见问题 23。 |

## 未纳入本次核对的行

以下行原状态为「有/在审/未核实」之外的「未做」，不在本次核对范围：框架第一批以外的 Flame/Rive/Lottie、英语第二批与埋点、数学第 2 岛内容、语文剧情与词语接龙、物理观测关与复习关、化学故事与第二单元其余切片、家长与学生登录开发等。另外注意：#286（物理第二章音调观测关，F12）为开放 PR，与盘点中「未做」的观测关相关，需按同一规则（0024）审核。

## 变更记录

- 2026-12-03：项目总监核对支线首次核对，依据 origin/main（369206d）与开放/已合并的 PR 状态。
- 2026-12-03（第二次复核，同一分支追加提交）：复核全部 37 项的代码引用与 PR 状态。修正：计数口径（35 行 / 37 项，框架单列，不再计入「38 项」）；英语 90% 门槛的依据行（通过判定在第 52 行，第 7 行常量未被引用）；新增问题 12–14（物理入口未拦截、0024 第 5 条与在途物理 PR、英语常量未用）。物理第一章应用关不存在、英语与物理的判题接入、化学 3★ 无调用方、各 PR 状态均已重新核对，结论不变。
- 2026-12-03（第三次复核，同一分支追加提交）：核对 #301 最新审核（2026-12-02 17:48 通过，head e1dd0b9），修正汇总表（新增「在审待合并」列）、问题 4 与逐项；补充 0025 冻结条款（问题 15）。其余逐项结论经抽查未变。
- 2026-12-03（第四次复核，同一分支追加提交）：以 origin/main（369206d）重新抽查关键结论：物理 entry.dart 第 96、103 行两个按钮无 isUnlocked 判断，第一章应用关无页面；化学 recordReview 无 lib 调用方、chemistryReviewInterval = null；英语 spaced_review 只被测试调用；英语 unit_acceptance.dart 第 52 行；game_kit 仅语文引用（16 个文件）。结论不变。删除汇总段重复的一句。
- 2026-12-03（第五次复核，同一分支追加提交，本次由定时核对任务执行）：逐条抽查 origin/main 代码与 PR 状态。修正两项：英语「补救练习」由「完成」改为「部分完成」（补救作答不判题，见问题 16）；数学「等级解锁与第 2 岛入口」由「完成」改为「部分完成」（经验与等级仅会话内，见问题 17）。汇总表相应调整（英语 4/3，数学 2/1，合计 28/5）。已复核确认：化学 recordReview 无 lib 调用方；英语 spaced_review 仅测试调用；物理 entry.dart 第 95–104 行两个按钮无 isUnlocked 判断；英语 acceptancePassRate 未被引用；game_kit 仅 apps/chinese 引用（16 个文件）；#290 相对 main 无差异；#297 已关闭未合并；#296、#298 仍为开放。其余结论未变。
- 2026-12-03（第七次复核，同一分支追加提交，本次由定时核对任务执行，基于 origin/main 369206d）：复核 37 项的状态与 PR 状态（#254、#262、#265、#282、#280、#284、#291、#292、#288、#271、#253、#229、#240、#239 已合并；#211 已关闭；#286、#290、#296、#298、#301 开放；#297 已关闭；#301 head 仍为 e1dd0b9）。核对结论未变，汇总表未变。修正：(a) 化学「仪器配对」与物理第三、五章概念关的文件均只在 PR 分支，main 中不存在，已在逐项表中注明；(b) 物理第一章应用关的依据补充 docs/product/physics.md 第 2.1 节（第 34 行）与第 2.2 节（第 42 行）的章结构规定，与第 6.2、6.4 节不一致（问题 3）；(c) 逐项表中已存在的路径与行号抽查通过（英语、数学、语文、物理 P1–P4、化学 E1–E4 判题与 quiz_page.dart:119）。新发现：无新增问题。
- 2026-12-03（第六次复核，同一分支追加提交，本次由定时核对任务执行）：补充化学 E3 缺少「真实结果」环节、E4 与设计「首版不做」冲突、E2 设计文档未同步（问题 18），以及英语、数学第一单元核对状态（问题 19）；E3 由「完成」改为「部分完成」，汇总表同步。其余结论经抽查未变。
- 2026-12-03（第八次复核，同一分支追加提交，本次由定时核对任务执行，基于 origin/main 369206d）：独立重读代码与 PR 状态，抽查上表大部分依据，结论与既有表一致，未发现与 main 不符的引用。确认三处既有判断：英语「Unit 2、3 知识点清单」为部分完成（清单仍为草稿）；数学「等级解锁与第 2 岛入口」为部分完成（门槛为占位值）；化学 E3 为部分完成（见问题 18）。补充一处：物理「第一章徽章预览、闯关顺序」应为部分完成，进度只存于 `_PhysicsEntryState` 内存变量（apps/physics/lib/entry.dart），离开页面即重置，判题与解锁逻辑本身无误。盘点表第一章「灯灯引导」「P1–P4」「Boss」结论不变。第八次复核未新增待决事项，本 PR 仍只提供核对结果，待总监审核，不合并。
- 2026-12-03（第九次复核，同一分支追加提交，本次由定时核对任务执行，基于 origin/main 369206d）：抽查既有结论，均与代码一致：英语补救作答只写入 `_answers`，末题直接 `_complete()`（apps/english/lib/ui/remediation_page.dart:109、116–120、42–46）；化学 E3 作答后显示正确答案与解释（quiz_page.dart:112–120）；数学 unit01 题库 6 题；英语 index.json Unit 1 validation 为 failed（assets/data/index.json:7）；`acceptancePassRate` 仅在定义处出现；game_kit 仅 apps/chinese（16 个文件）与 packages/shared 引用；化学 recordReview 在 lib 中仅出现于注释与定义，无调用方；PR #286 仍为开放。新增问题 20–23，并在物理「第一章章 Boss」行、共通表补充「身份服务」行（不计入合计）。汇总计数不变：完成 26、部分完成 7、未完成 3、在审待合并 1。
- 2026-12-03（第十次复核，同一分支追加提交，本次由定时核对任务执行，基于 origin/main 369206d）：抽查关键结论，均与代码一致：物理 entry.dart 第 95–104 行第二章概念关与 Boss 按钮无 isUnlocked 判断；apps/physics 无应用关页面与入口；化学 recordReview 仅出现于测试与注释，chemistryReviewInterval = null（config.dart:3）；英语 spaced_review 仅测试调用；英语补救作答 remediation_page.dart:109、116–120，末题 _complete() 见 :42–46；acceptancePassRate 仅定义处出现；game_kit 仅 apps/chinese（16 个文件）与 packages/shared 引用；数学 entry.dart:47 注释与题库 6 题。PR 状态复核：#254、#262、#265、#282、#280、#284、#291、#292、#288、#271、#253、#229、#240、#239 已合并；#211 已关闭未合并；#286、#290（files=0）、#296、#298、#301（head e1dd0b9）开放；#297 已关闭未合并。新增问题 24。汇总计数不变：完成 26、部分完成 7、未完成 3、在审待合并 1。
- 2026-12-03（第十一次复核，同一分支追加提交，本次由定时核对任务执行，基于 origin/main 369206d，main 自第十次复核未变）：确认 main 代码未变，既有引用仍成立：物理 entry.dart 第 82–85 行的 isUnlocked 判断仅用于 P 系列关卡按钮，第二章概念关与 Boss 按钮（第 95–104 行）仍无判断（见问题 12、22）；化学 recordReview 仅有定义（chemistry_scoring.dart:82）与注释、无 lib 调用方；英语 planDailyReview 仅定义（spaced_review.dart:99）；#290 相对 main 差异为 0 文件。PR 状态复核：#211、#229、#239、#240、#253、#254、#262、#265、#271、#280、#282、#284、#288、#291、#292 已合并或关闭；#297 已关闭未合并；#286、#290、#296、#298、#301、#317 开放（#301 head 仍为 e1dd0b9）。新增问题 25（在途 #306、#304、#299、#303）。汇总计数不变：完成 26、部分完成 7、未完成 3、在审待合并 1。

- 2026-12-03（第十二次复核，同一分支追加提交，本次由定时核对任务执行，基于 origin/main 369206d，main 未变）：重新抽查关键结论，均与代码一致：英语补救作答只写入 `_answers`，末题 `_complete()`（apps/english/lib/ui/remediation_page.dart:109、116–120、42–46）；英语 spaced_review 无 lib 调用方；化学 recordReview 无 lib 调用方、`chemistryReviewInterval = null`（config.dart:3）；物理 apps/physics/lib/entry.dart 第 95–104 行第二章概念关与 Boss 按钮无 isUnlocked 判断，apps/physics 无应用关页面；英语 acceptancePassRate 仅定义处出现；数学 entry.dart:47 注释与题库 6 题。PR 状态复核：#297 已关闭未合并；#290 开放（changed_files 为 0）；#286、#296、#298、#301（head e1dd0b91）开放；#254、#262、#265、#284、#292 等已合并。新增问题 26（#320–#323 在途与「未做」行、#269 引用）。汇总计数不变：完成 26、部分完成 7、未完成 3、在审待合并 1。

- 2026-12-03（第十三次复核，同一分支追加提交，本次由定时核对任务执行，基于 origin/main 369206d，main 未变）：重新抽查关键结论，均与代码一致：物理 entry.dart 第 95–104 行第二章概念关与 Boss 按钮仍无 isUnlocked 判断，apps/physics 无应用关页面与入口；英语 spaced_review 仅测试调用；英语补救作答 remediation_page.dart:109、116–120，末题 _complete() 见 :42–46；化学 chemistryReviewInterval = null（config.dart:3），recordReview 无 lib 调用方；game_kit 仅语文引用。PR 状态复核：#290 开放且相对 main 差异为 0 文件；#301（head e1dd0b9）、#296（head 9fd5074）开放未变；#297 已关闭；#286、#298、#299、#300、#303、#304、#306 开放。新增在途 #327（化学第一单元 36 题数据化，问题 27）。修正：化学「学习进度页」由「完成」改为「部分完成」（问题 28）；汇总表化学 6/3、合计 25/8。
- 2026-12-03（第十四次复核，同一分支追加提交，本次由定时核对任务执行，基于 origin/main 870ed65。369206d 之后 main 仅新增 #329 的 docs/decisions/0026 与 README，代码无变化）：独立重读代码并核对行号，既有结论与代码一致。PR 状态复核：#286、#290（files=0）、#296、#298、#299、#300、#301（head e1dd0b9）、#303、#304、#306、#317、#320–#323、#327 均为开放未合并；#297 已关闭未合并；#254、#262、#265、#284、#291、#292、#288、#271、#253、#229、#240、#239 已合并；#190 为开放 issue。修正：化学 E3 行的依据改为 quiz_page.dart:115–118（显示对错、正确答案与解释），「缺真实结果展示」的结论不变；英语补救行补充 test/remediation_page_test.dart:70–75（测试断言任一选项可前进，即测试也按不判题编写，问题 16 同步）；物理「灯灯引导」标明仅首关；语文「阅读选择题」标明题量仅 3 题。新发现：无新增问题。汇总计数不变：完成 25、部分完成 8、未完成 3、在审待合并 1（合计 37 项，框架单列）。本次未合并任何 PR，PR #317 仍为唯一审核入口。
- 2026-12-03（第十五次复核，同一分支追加提交，本次由定时核对任务执行，基于 origin/main 870ed65，main 代码未变）：从 origin/main 重新检出并逐项抽查 37 项的判题与接线代码，包括：英语 falling_round.dart:56、word_uno.dart:93、twenty_questions.dart:51–62、unit_acceptance.dart:52–60、unit_list_page.dart:23–27、remediation_page.dart:109、116–120、42–46、spaced_review.dart 仅测试引用；数学 unit01/judge.dart、unlock/island_unlock.dart（占位门槛）、entry.dart:47 会话内经验；语文 match/radical_pick/reading/sentence_fill 的 session 判题与 entry.dart 接线、chinese-unit1.json note；物理 first_slice/core/readings.dart:9–13、core/speed_answer.dart、core/uniform_motion.dart、p4 与 ch02 判题、ch01_boss_logic.dart、entry.dart 第 95–104 行无 isUnlocked 判断、apps/physics 无应用关；化学 quiz_page.dart:48–52、u1_drop_select_page.dart:40–45、entry.dart:131–223 2★/3★ 接线、config.dart:3、progress_page.dart:80、chemistry_scoring 无持久化；共通 services/identity SmsSender 与 LocalLogSmsSender、apps/hub/lib/registry.dart 五学科登记。PR 复核：#290 开放且 changed_files=0；#297 已关闭未合并；#286、#296、#298、#299、#301（head e1dd0b9）、#303、#304、#306、#320–#323、#327 开放未合并；#317 开放（head a6931de，changed_files=1）；其余引用的 PR 均已合并或关闭，状态与文档一致。结论：37 项的完成度判定与第十四次复核一致，汇总计数不变：完成 25、部分完成 8、未完成 3、在审待合并 1。新增问题 29（语文拼音与偏旁待逐字核对，仅作上线前待办）。本次未合并任何 PR，PR #317 仍为唯一审核入口。
- 2026-12-03（第十六次复核，同一分支追加提交，本次由定时核对任务执行。分支先合并 origin/main 870ed65，未改写历史）：确认 origin/main 自 369206d 起 apps、packages、services 无代码改动（`git diff --name-only 369206d origin/main -- apps packages services` 为空），既有代码引用仍成立。抽查：英语补救 `remediation_page.dart:109、116–120、42–46` 仍不判题；物理 `entry.dart` 第 95–104 行第二章概念关与 Boss 按钮无 isUnlocked 判断，apps/physics 无应用关页面；化学 `config.dart:3` 为 null、`recordReview` 无 lib 调用方；英语 `spaced_review.dart` 仅测试调用；数学第 2 岛入口为文字页、无可进入内容。PR 状态：#290 开放且 files=0；#297 已关闭未合并；#301 开放（head e1dd0b91）；#317 为本核对 PR，开放待审。新增问题：无。汇总计数不变：完成 25、部分完成 8、未完成 3、在审待合并 1。本次未合并任何 PR。

- 2026-12-03（第十七次复核，同一分支追加提交，本次由定时核对任务执行。分支已合并 origin/main ffeb216，未改写历史）：基线由 870ed65 更新为 ffeb216。main 自上次复核后，英语 #320（埋点）、#321（每日学习计划）、#323（单元验收入口改为按数据读取）及共通 #322（登录凭证类）已合并。逐项抽查 37 项的判题与接线代码，结论与既有表一致，无判级变化。更新行号：英语补救 remediation_page.dart:120、127–133、131；英语 Unit 2、3 清单改由 unit2/3.json 读取（unit_loader.dart:97–98）；物理 entry.dart 第二章概念关与章 Boss 按钮为第 98、105 行；数学 IslandUnlockTable 仍为占位值。核对 PR 状态：#286、#290（files=0）、#296、#298、#299、#301（head e1dd0b9，数据化已用 unit1_match.json，Dart 文件仅为加载器）、#303（物理第六章概念关，新开放，题目为 Dart 常量文件 ch06_mass_density_questions.dart，与 0024 第 1 条冲突，需总监裁定）、#304、#306、#317（本核对 PR）开放；#297 已关闭未合并；#327（化学第一单元数据化）开放。汇总计数不变：完成 25、部分完成 8、未完成 3、在审待合并 1。本次未合并任何 PR。