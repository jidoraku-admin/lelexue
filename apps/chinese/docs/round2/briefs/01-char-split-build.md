# 语文-汉字工坊·字卡拆字拼字（要求页 01，试点）

【开发｜语文｜#4172】新增模板「字卡拆字拼字」，替换并升级 `workshop_page.dart`、`radical_pick_page.dart`（评估重做项 #1、#3，优先级高，原趣味分：工坊 3.5、偏旁选字 2.3）。

## 1. 玩法规则与动手怎么学会
- 一句话：屏幕上给一个空「字格」，下方散放若干部件块，孩子**把部件拖到字格对应位置拼成字**，拼对即发光并读音，随后出现字理一句。
- 一组约 5 分钟：5–6 个字；先拼两件的字，再到三件。
- 动手才能学会：拖拽摆位置本身就是字形知识（偏旁在左/上/外，决定字义）；位置对→吸附、合成字发光；位置错→弹回并提示「它和什么有关」，不扣分。
- 三档自选沿用现有：基础（落点有提示框）、标准（无框）、提高（候选里混入本课其他字的部件，自己找）。
- 归类：现状半操作（点选）/做题式 → 改成严格操作式。

## 2. 文件结构与类名
- `lib/domain/char_build_data.dart`：`CharBuildItem`（`id`、`char`、`parts`、`layout`、`reason`、`audio`）、`parseCharBuildItems(Map<String,dynamic>)`（字段缺失抛 `FormatException`，风格同 `parseWordChainRounds`）。
- `lib/domain/char_build_session.dart`：`CharBuildSession(List<CharBuildItem> items, AnswerReporter onAnswer, {WorkshopTier tier})`；`submit(String itemId, Map<String,String> placement)` → `CharBuildOutcome { correct, wrong }`；属性 `wrongCount`、`highlightAnswer`（错两次高亮）、`isDone`、`current`。
- `lib/domain/char_build_adapter.dart`：把 `CharBuildItem` 转为共通 `DragBuildConfig`（`id`=item.id；`slots`=布局槽；`parts`=部件块+干扰块；`layout`；`solution`；`ordered=false`；`checkMode`；`lockCorrect=true`；`allowHints=true`；`shuffleSeed`）。
- `lib/ui/char_build_page.dart`：`CharBuildPage`，用共通 `DragBuildView`，外框 `LessonScaffold(subject:'chinese', phase:1, step, total)`，反馈 `FeedbackSheet.correct/.explain`，收尾 `ResultScaffold`。
- 部件块外观抽到 `lib/ui/char_part_tile.dart`，供要求页 02、04 复用。
- 数据 `assets/tongbian/g3a/chinese-unitN-charbuild-items.json`（契约 v1，`itemType: "chinese.char_build"`）。字段：`id`、`params.char`、`params.parts[]`（`{text, slot}`）、`params.layout`（`left-right`/`top-bottom`/`outside-in`）、`params.distractors[]`、`params.reason`（字理一句）、`params.audio`（读音资源 id）、`params.lesson`、`knowledgePoint`。数据由现有 workshop/radical 的偏旁→字数据转写；**部件位置表需补**（评估 §6 #1），不补代码。
- 旧 `workshop_page.dart`、`radical_pick_page.dart` 保留到新页通过验收后再另开 PR 下线，本要求页不删。

## 3. 状态管理
- `CharBuildSession` 持有当前题、错次、结果；`CharBuildPage` 的 State 持有 session 与 `DragBuildEngine`，`dispose()` 时释放 engine。
- 中途退出：已完成的字照常经 `mastery_publisher` 上报；未完成的下次重来，不弹惩罚提示。错题队尾再来（沿用工坊现状）。不自建存储。

## 4. 共通组件与题库接口签名
- 组件：`DragBuildView({engine, submitLabel, undoLabel, clearLabel, onSubmitted?})`、`LessonScaffold({subject, title, onClose, body, phase, step, total, trailing?, feedback?})`、`FeedbackSheet.correct/.explain(message, mascot?)`、`ResultScaffold({learnedNames, onPrimary, onGrowth, principle?, rewardLine?, primaryLabel, mascot?})`、`LxButton.primary/.secondary`、`LxCard`、`Mascot`。
- 玩法框架：`DragBuildConfig({onAnswer, onResult?, id, slots, parts, layout, solution?, judge?, ordered, checkMode, critical, lockCorrect, allowHints, shuffleSeed})`、`DragBuildEngine`、`GameMechanic.start(config)` / `dispose()`；`onAnswer` 上报 `GameAnswer(itemId, correct, durationMs)`。
- 题库：`pickForSession(items, PickRule({stage, grade, unit, knowledgePoints, count, seed}))`；`validateQuestion(q, registry:, assetIds:)`（新 itemType `chinese.char_build` 需在语文 registry 注册；共通没有的字段先在 #4255 提需求）。
- 收尾道理沿用 `workshopPrinciple(Iterable<String> radicals)`，三档沿用 `WorkshopTier`、`workshopQuestionsFor`。

## 5. 样板游戏
- 样板课：第一单元第 1 课（沿用 workshop 现有样板课）；样板代码参照 `workshop_bridge_session.dart`（错两次高亮）与 `workshop_bridge_page.dart`（`LessonScaffold` 用法）。
- 验收：①拖对→吸附+读音+字理；②拖错→弹回不扣分；③错两次高亮；④三档切换；⑤换第二单元数据不改代码即可玩。
- 试点初稿质量与返工量记入 `docs/planning/round2-pilot-report.md`。

## 6. 单元测试要求
- `char_build_session_test.dart`：位置全对→correct 且上报 `GameAnswer(correct:true)`；位置错→wrong、`wrongCount++`；错两次 `highlightAnswer`；三档候选整理。
- `char_build_data_test.dart`：解析合规数据；缺字段抛 `FormatException`；`parts` 拼合结果与 `char` 一致（口径同 `radical_verify_test.dart`）。
- 数据驱动：unit1、unit2 两份数据各跑同一套规则测试。
- `char_build_page_test.dart`：拖拽后出现 `FeedbackSheet`；返回不崩；无计时控件。
- 附 `flutter analyze`、`flutter test` 完整输出与 head sha。

## 7. 不累七条（本游戏特有）
- 5–6 字一组；拖错只弹回，不计分不扣血；同偏旁字连续不超 3 个；连错 2 次自动高亮并换更易的字；拼成先说「你拼出了___」；无计时。

## 8. 改造来源与许可证
- 玩法类型：拼图/搭建（部件块拖到字格）。不引入开源项目；不照搬商业游戏。
