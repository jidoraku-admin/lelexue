# 英语-猜词加分拣篮（要求页）R8，T3 分拣篮

> 依据：assessment.md §4 R8；docs/architecture/shared/game-brief-template.md；决定 0081、0082、0022。格式同 R1（试点）；R1 先交私有库，本页等 R1 返工量出来后批量交付。

## 1. 玩法规则与动手怎么学会

- 一句话：保留是/否提问玩法并加图与分类提示；开场热身用分拣篮，把词拖进 a 篮或 an 篮（颜色、数量同理），并听读音差别。
- 替换谁：20 个问题（guess_game_page，3.0）（评估表原为做题式）；重做后为操作式。
- 一组流程（约 5 分钟）：听或看指令 → 动手拖、摆或选 → 画面立刻反馈（对：肯定并读出；错：回弹可重来，不扣分）→ 一组结束给「今天学会了什么」。
- 动手才能学会：拖放、摆放动作本身就是知识，画面反馈即规则。

## 2. 文件结构与类名

- `apps/english/lib/domain/guess_sort_round.dart`：`GuessSortRound`（纯 Dart，进度、重来、降档）。
- `apps/english/lib/domain/guess_sort_adapter.dart`：从单元数据转为游戏项。
- `apps/english/lib/ui/guess_sort_page.dart`：`GuessSortPage`，只做展示。
- 新课只改数据（0082）：`apps/english/assets/data/pep/unit<N>.json` 或其旁的 `guess_sort.json`；字段：篮子标签 groups[]、物件 items[]、归属 group、读音提示、词图。**代码里不得写死任何课的内容。**

## 3. 状态管理

- 状态在 `GuessSortRound` 中，页面 `State` 创建并在 `dispose` 释放；进度写入走共通 `ProgressStorage`（scope `english.guess_sort`），不自建存储。
- 学会的内容接入既有 `word_card_album` 或成长主线（assessment.md §5）。

## 4. 共通组件与题库接口签名

- 引擎：GuessEngine（GuessConfig）加 SortEngine（mode、groups）；`AnswerReporter = void Function(GameAnswer)`，`GameAnswer({itemId, correct, durationMs})`；记分 `pointsForStreak(int)`。
- 外框 `LessonScaffold(subject, title, onClose, body, phase, step, total)`；反馈 `FeedbackSheet.correct / .explain`；结算 `ResultScaffold(learnedNames, onPrimary, onGrowth, primaryLabel)`；按钮 `LxButton.primary`。
- 题库：`pickForSession(items, PickRule(stage, grade, unit, knowledgePoints, itemType: 'choose', count: 8, seed))` → `List<ItemRef>`；题目契约 v1 过 `validateQuestion`；判定沿用 kit_guess_round.dart 现有判定；分拣用 SortEngine 的 groups 判定。
- 缺少的共通能力先在 #4255 提需求。

## 5. 样板游戏

- 现有样板：`lib/ui/guess_game_page_page.dart`（或同名页面）与 `lib/domain/kit_guess_round.dart`（Round 类与页面分离）。
- 样板课：PEP 三上 Unit 1；验收口径：换成 Unit 2 数据不改代码即可玩。

## 6. 单元测试要求

- `test/guess_sort_round_test.dart`：判定、重来不扣分、连续答错降档、一组结束产出已学内容。
- 数据驱动：两个单元数据各跑一遍通过。
- PR 附 `flutter analyze`、`flutter test` 完整输出与 head sha。

## 7. 不累七条（0081）自查

- 一组约 5 分钟、随时可停不丢进度；一屏一件事；无倒计时、扣血、公开排行；同题型连续不超 3 题；连续答错自动降档并提示；完成先肯定收获、断签不惩罚；遵守 0043。

## 8. 改造来源与许可证

- 玩法类型：猜谜类（已成熟）加分类玩法。只借玩法类型，不照搬任何商业游戏的名字、角色、美术、关卡。
- 引擎复用 `packages/shared` game_kit；不引入其他开源代码，若要借用须先按模板 §4 建 `docs/third-party.md` 登记。
- 是否需专用代码：否。U3 k002 的 a / an 演示以本模板做样板课
