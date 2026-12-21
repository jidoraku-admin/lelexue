# 英语-词卡拖拼（要求页，试点）R1，模板 T1

> 依据：assessment.md §4 R1；docs/architecture/shared/game-brief-template.md；决定 0081、0082、0022。
> **本页是试点**，先交私有库出初稿，返工量记入 docs/planning/round2-pilot-report.md。

## 1. 玩法规则与动手怎么学会

- 一句话：听到一个单词，把字母块拖进空格拼出来，拼对时词的图标一点点「长」出来。
- 一组流程（约 5 分钟，6–8 个词）：听音 → 拖字母块（有拼读块用拼读块，没有按字母）→ 点「检查」→ 拼对：图标长全并读出整词；拼错：错块弹回，已对的位置保留，可无限重拼不扣分。
- 动手才能学会：拖放动作本身就是拼写；图标「长」的程度等于已拼对的块数，画面反馈就是单词结构。
- 评估表归类：替换前为做题式（认读步、看图选词、青蛙吃虫，趣味 2.5–3.0）；重做后为操作式。同时吸收 R9（遮词自测、听写：听音拼词即听写）。

## 2. 文件结构与类名

- `apps/english/lib/domain/word_drag_round.dart`：`WordDragRound`（纯 Dart：一组词的进度、重拼、降档）、`WordDragItem({id, word, parts, iconId, audioId})`。
- `apps/english/lib/domain/word_drag_adapter.dart`：`List<WordDragItem> wordDragItemsFromUnit(Unit unit, {int seed})`，把 `Word` 与 `phonicsFor(word)` 转成项（无拆分则按字母切）。
- `apps/english/lib/ui/word_drag_page.dart`：`WordDragPage`，只做展示，内嵌共通 `DragBuildView`。
- 新课只改数据（0082）：`apps/english/assets/data/pep/unit<N>.json` 的词表（与将来的拼读拆分）。**代码里不得写死任何课的词。** 字段：词 `en`、拼读块 `parts[].letters`、图标 id（沿用 `word_icon.dart`）、音频（沿用词音频清单）。

## 3. 状态管理

- `WordDragRound` 持有：当前词索引、`DragBuildEngine`、本组答错计数、当前难度档（块数）。连续答错 2 次自动降档（块更少或给首字母）并提示「换个简单点的」。
- 状态放纯 Dart 类（无 Flutter 依赖）；页面 `State` 在 `initState` 创建、`dispose` 释放。进度写入走共通 `ProgressStorage`（`read/write/remove(ProgressKey)`），不自建存储。
- 学会的词接入既有 `word_card_album`（`albumStateForStars` 等，不新增存储格式）。

## 4. 共通组件与题库接口签名

- 玩法：`DragBuildConfig({onAnswer, onResult?, id, slots, parts, layout, solution?, judge?, ordered, checkMode, critical, lockCorrect, allowHints, shuffleSeed})` + `DragBuildEngine`；界面 `DragBuildView(engine:, submitLabel:, undoLabel:, clearLabel:, onSubmitted:)`。建议 `ordered: true, lockCorrect: true, allowHints: true, critical: false`。
- `AnswerReporter = void Function(GameAnswer)`，`GameAnswer({itemId, correct, durationMs})`：每次提交回调一次；记分用 `english_game_adapter.dart` 的 `pointsForStreak(int)`（框架本身不计分）。
- 外框 `LessonScaffold(subject, title, onClose, body, phase, step, total)`；反馈 `FeedbackSheet.correct(message:)`；结算 `ResultScaffold(learnedNames, onPrimary, onGrowth, primaryLabel)`；按钮 `LxButton.primary`。
- 题库：`pickForSession(items, PickRule(stage, grade, unit, knowledgePoints, itemType: 'choose', count: 8, seed))` → `List<ItemRef>`，再回查词表；题目契约 v1 须通过 `validateQuestion`。缺少的共通能力先在 #4255 提需求。

## 5. 样板游戏

- 现有样板：`lib/ui/frog_pond_game_page.dart` 与 `lib/domain/kit_falling_round.dart`（Round 类与页面分离，经 `game_kit_bridge.dart` 接共通引擎），测试样板 `test/kit_guess_round_test.dart`。
- 本游戏样板课：PEP 三上 Unit 1。验收口径：换成 Unit 2 数据，不改一行代码即可玩。

## 6. 单元测试要求

- `test/word_drag_round_test.dart`：拼对进下一词；拼错已对块保留、可重拼不扣分；连续答错 2 次降档；一组结束给出已学词。
- 数据驱动：Unit 1 与 Unit 2 两份数据各跑一遍通过；含多词短语（空格与标点各占一段）。
- 适配层：无拆分时按字母切，`phonicsMatches` 为真。
- PR 附 `flutter analyze`、`flutter test` 完整输出与 head sha。

## 7. 不累七条（0081）自查

- 一组约 5 分钟、随时可停不丢进度；一屏一件事；无倒计时、扣血、公开排行；同题型连续不超 3 题；连续答错自动降档并提示；完成先肯定收获、断签不惩罚；遵守 0043。
- 本游戏特别：错了不扣血；提示键始终可用。

## 8. 改造来源与许可证

- 玩法类型：拼图、拼字类成熟玩法；只借「拖块拼序」形式，不照搬任何商业游戏的名字、角色、美术、关卡。
- 引擎复用本仓库 `packages/shared` 的 game_kit；不引入其他开源代码。若要借 Flame（MIT）等，须先按模板 §4 建 `docs/third-party.md` 登记。

## 9. 讲明白方向

- 无独立短片。拼出词后点图标听读音；与 U3 k002 a / an 分拣（R8，T3）互补。
