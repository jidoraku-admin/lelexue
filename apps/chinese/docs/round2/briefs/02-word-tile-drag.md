# 语文-词卡拖拼（选词填空/选词迁移，要求页 02）

【开发｜语文｜#4172】新增模板「词卡拖拼」，替换 `sentence_fill_page.dart`（评估重做项 #5，优先级高，原趣味分 2.3；选词迁移 `transfer` 同模型并入）。

## 1. 玩法规则与动手怎么学会
- 一句话：句子里有 1–2 个空，下方有词卡，**孩子把词卡拖进空里，句子当场变成一句话，并显示句意变化**（如「飞快地跑」→「慢慢地跑」，小芽一句话点评）。
- 一组约 5 分钟：6 句；同一句可换词试（不限次），选定后点「就这个」确认。
- 动手才能学会：词放进去句意随画面变，孩子在换词中体会词语轻重与搭配，而不是读完选 A/B。
- 归类：做题式（填空）→ 操作式。

## 2. 文件结构与类名
- `lib/domain/word_tile_data.dart`：`WordTileItem`（`id`、`sentence`（空用 `___`）、`candidates`、`answers`、`hints`（每个候选词放入后的句意提示，可选））、`parseWordTileItems`。
- `lib/domain/word_tile_session.dart`：`WordTileSession(List<WordTileItem>, AnswerReporter)`；`place(slotIndex, wordId)`、`remove(slotIndex)`、`confirm()` → `WordTileOutcome { correct, wrong }`；`currentSentence`、`hintFor(wordId)`。
- `lib/domain/word_tile_adapter.dart`：复用现有 `sentence_fill_adapter.dart` 的取题逻辑，从 `SentenceFillQuestion{id, sentence, options, answer}` 转 `WordTileItem`；**旧题数据不改**，新增可选 `params.hints`。
- `lib/ui/word_tile_page.dart`：词卡用 Flutter 自带 `Draggable`/`DragTarget`（不引包）；外框 `LessonScaffold(phase:1)`；确认 `LxButton.primary`；反馈 `FeedbackSheet.correct/.explain`；词卡外观复用 `lib/ui/char_part_tile.dart`（来自要求页 01）。
- 数据：沿用 `assets/tongbian/g3a/chinese-unitN.json` 句中选词数据（itemType `chinese.sentence_fill`）。

## 3. 状态管理
- `WordTileSession` 持有放置状态；Page 的 State 持有 session；退出不保存半句，已确认的题按现有 `mastery_publisher` 上报。

## 4. 共通组件与题库接口签名
- 组件：`LessonScaffold`、`LxButton`、`LxCard`、`FeedbackSheet`、`ResultScaffold`、`Mascot`。
- 玩法框架：优先复用 `DragBuildConfig`/`DragBuildView`（槽=空位、部件=词卡、`ordered=true`）；若不合用，改自写 Draggable 并在初稿里写明理由。
- 题库：`pickForSession(items, PickRule(itemType: 'chinese.sentence_fill', unit, count: 6, seed))`；`validateQuestion`；上报 `GameAnswer(itemId, correct, durationMs)`。

## 5. 样板游戏
- 样板：现有 `sentence_fill_page.dart` + `sentence_fill_session.dart`（`SentenceFillConfig({questions, onAnswer})`、`SentenceFillSession(config, {clock})`）。样板课：第一单元第 1 课；验收：拖入句子变、可换词、确认判对错、换第二单元数据不改代码。

## 6. 单元测试要求
- session：放入/取出/确认；双空句；错答再试；数据驱动 unit1/unit2；适配层转换结果与旧答案一致（对照 `sentence_fill_items_contract_test.dart`）；widget 测试：拖放后句子文本更新。附 analyze/test 输出与 head sha。

## 7. 不累七条（本游戏特有）
- 无计时；换词不限次不扣分；同句式连续不超 3 句；连错 2 次自动留两个候选并提示；完成肯定「你用对了___个词」。

## 8. 改造来源与许可证
- 玩法类型：搭建（积木式放入）。不引入开源项目。
