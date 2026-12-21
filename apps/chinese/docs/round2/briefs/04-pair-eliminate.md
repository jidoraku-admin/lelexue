# 语文-配对消除（字音配对、找字，要求页 04）

【开发｜语文｜#4172】在要求页 01 的卡片组件上新增「配对消除」皮，替换 `match_page.dart`（评估 #2，中，原 2.3）与 `radical_grid_page.dart` 的找字（评估 #6，低，原 2.5）。

## 1. 玩法规则与动手怎么学会
- 字音配对：字卡与拼音卡**拖到一起碰撞**，配对成功两卡消除并读音；配错弹开。
- 找字：字格里同偏旁的字，点一个后其余同偏旁字一起发光并连消；字格静止不动（保留 S-45-z）。
- 一组约 5 分钟：字音 6 对、找字 3 格。动手才能学会：对碰/连消的画面反馈即字音、偏旁归类。

## 2. 文件结构与类名
- 复用 `MatchSession(config, {clock, rightOrder})`、`MatchOutcome {selected, correct, wrong}`；找字复用现有 falling 的数据和判定。
- 新增 `lib/ui/pair_eliminate_page.dart`（`PairEliminatePage`，参数 `mode: pinyin|radical`），复用 `lib/ui/char_part_tile.dart`（来自 01）。数据不变，无新增字段。

## 3. 状态管理
- 状态在现有 session；Page 的 State 持有 session，销毁时不遗留 timer。

## 4. 共通组件与题库接口签名
- `MatchConfig({onAnswer, pairs})`、`MatchEngine`；`FallingChoiceConfig`、`FallingChoiceEngine`；`LessonScaffold`、`LxCard`、`ChoiceTile`、`FeedbackSheet`、`ResultScaffold`；题库 `pickForSession`（itemType `chinese.match` / `chinese.falling`）。

## 5. 样板游戏
- 样板：现有 `match_page.dart`。样板课：第一单元第 1 课；验收：配对成功消除并发声、配错弹开、换课数据不改代码。

## 6. 单元测试要求
- 沿用 `match_session_test.dart`、`falling_group_test.dart`；新增 widget 测试：消除后卡片数减少、全消除后出结算；数据驱动 unit1/unit2。附 analyze/test 输出与 head sha。

## 7. 不累七条（本游戏特有）
- 无倒计时，找字静止；连错 2 次自动高亮一对；同模式连续不超 3 轮。

## 8. 改造来源与许可证
- 玩法类型：消除/连线。不引入开源项目。
