# 语文-词牌搭路（词语接龙，要求页 03）

【开发｜语文｜#4172】新增模板「词牌搭路」，替换 `word_chain_page.dart` 的外观与手感（评估重做项 #4，优先级中，原趣味分 3.0）。**规则 `word_chain_rule.dart`、`WordChainSession` 保留不动。**

## 1. 玩法规则与动手怎么学会
- 一句话：起点词牌在路口，孩子把手牌里能接上的词拖到路的下一格，**接上的词牌铺成一段路，接不上路就断（弹回，不扣分）**；铺到终点小芽过桥。
- 一组约 5 分钟：4–5 条短路，每条 3–4 张牌。
- 动手才能学会：摆牌成路，用「接龙字」连接前后词，路通不通就是知识的画面反馈。
- 归类：半操作 → 操作式。

## 2. 文件结构与类名
- 复用：`WordCard{id, word, key}`、`WordChainRound{id, start, hand, hint, lesson}`、`WordChainSession(round, onAnswer)`、`parseWordChainRounds`；数据 `chinese-unitN-wordchain-items.json` 不变，无新增字段。
- 新增：`lib/ui/word_road_page.dart`（`WordRoadPage`，持有 `WordChainSession`）、`lib/ui/word_road_board.dart`（路面，格数由 `WordChainRound.linkCount` 决定）。
- 玩法框架沿用 `CardPlayConfig`/`CardPlayEngine`（现页已使用），不重造。

## 3. 状态管理
- 状态仍在 `WordChainSession`；已铺格由 Page 的 State 从 session 读出，不另存。

## 4. 共通组件与题库接口签名
- `LessonScaffold`、`LxCard`、`FeedbackSheet`、`ResultScaffold`、`Mascot`；`CardPlayConfig`/`CardPlayEngine`；`WordChainSession(WordChainRound round, AnswerReporter onAnswer)`；题库 `pickForSession(items, PickRule(itemType: 'chinese.word_chain', unit, count, seed))`。

## 5. 样板游戏
- 样板：现有 `word_chain_page.dart`。样板课：第一单元第 1 课；验收：接上铺路、接不上弹回、全接完过桥、换数据不改代码。

## 6. 单元测试要求
- 现有 word_chain 规则测试不得破坏；新增 widget 测试：铺路格数 = 已接牌数；数据驱动 unit1/unit2。附 analyze/test 输出与 head sha。

## 7. 不累七条（本游戏特有）
- 路断只弹回、无倒计时；同接龙字连续不超 3 张；连错 2 次高亮可接牌；完成说「你接对了___条路」。

## 8. 改造来源与许可证
- 玩法类型：搭路/连接（只借「铺路」概念）。不引入开源项目。
