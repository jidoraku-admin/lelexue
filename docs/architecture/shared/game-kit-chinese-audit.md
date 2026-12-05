# 玩法框架语文适配审核（S-09-e，共通-30）

【能力｜共通｜#23】关联 #825。依据：0010、0039 裁-3/裁-4、`game-kit.md`、`packages/shared/lib/game_kit/`（PR #592）、`apps/chinese`。审核日期：2026-12-05。供 CH-04-b、CH-07-b、CH-09-a、CH-13-a 使用。

## 1. 结论

- 语文 16 处 `package:shared/game_kit/game_kit.dart` 引用（lib 9 处、test 7 处）**只用框架的数据类型**：`GameItem`、`GameAnswer`、`MatchConfig`、`FallingChoiceConfig`、`CardPlayConfig`、`AnswerReporter`。没有任何地方使用框架引擎（`MatchEngine`、`FallingChoiceEngine`、`CardPlayEngine`、`GuessEngine`），也没有实现 `GameMechanic`。
- 配对、选偏旁、句子填空的会话逻辑在语文自己的 `*_session.dart` 中，通过 `config.onAnswer` 上报对错与用时，符合 0010 第 3 条（框架不计分）。
- CH-04-b、CH-07-b、CH-09-a 的接入口径：**语文适配层构造 Config（已有 `chinese_unit1_adapter.dart`）；配对的会话可继续留在学科内，出牌与下落选择尚无界面与会话，可直接挂载框架引擎。共通不强制迁移已有会话。**

## 2. 逐项审核

| 玩法 | 语文现状 | 框架对应 | 审核意见 |
| --- | --- | --- | --- |
| 字与拼音配对（CH-04） | `buildMatchConfig` + 自有 `MatchSession`、`MatchPage` | 配对 `MatchConfig`（成对条目共用 id） | 数据契约与框架一致。CH-04-b 核对：每对两段文本同 id、id 唯一。会话不迁移也合规。 |
| 词语接龙（CH-07） | 仅有 `buildCardPlayConfig`（同偏旁可接）；无界面、无会话，只被测试引用 | 出牌 `CardPlayConfig`（`attribute` 相同可接） | 偏旁作 `attribute` 与框架一致。CH-07-b 可直接挂载 `CardPlayEngine`，不新增框架机制（0039 裁-3）。链规则（CH-07-a）若超出「属性相同」，须在适配层处理，不进框架。 |
| 限时选择（CH-09） | 仅有 `buildFallingConfig`（目标为偏旁一致的字，干扰为其余）；无界面、无会话，只被测试引用 | 下落选择 `FallingChoiceConfig` | CH-09-a 可直接挂载 `FallingChoiceEngine`。限时与数值表属学科内配置（CH-09-b），框架只出对错与用时。 |
| 选偏旁、句子填空、阅读 | 自有 session，只用 `GameItem`、`GameAnswer` | 无对应首批玩法（单选形态） | 不是框架玩法，保持学科内。引用 `GameItem`、`GameAnswer` 属正常复用。 |

## 3. CH-13-a 框架复用审计清单（16 处引用）

| 类别 | 文件 | 使用的框架符号 | 判定 |
| --- | --- | --- | --- |
| lib | `entry.dart` | `MatchConfig`（经 `buildMatchConfig`）、`AnswerReporter` | 真使用（数据类型） |
| lib | `domain/chinese_unit1_adapter.dart` | `MatchConfig`、`CardPlayConfig`、`FallingChoiceConfig`、`GameItem`、`GameCard` | 真使用（适配层） |
| lib | `domain/match_session.dart`、`ui/match_page.dart` | `MatchConfig`、`GameItem`、`GameAnswer` | 真使用（配置与上报） |
| lib | `domain/radical_pick_adapter.dart`、`domain/radical_pick_session.dart`、`domain/sentence_fill_adapter.dart`、`domain/sentence_fill_session.dart`、`ui/reading_page.dart` | `GameItem`、`GameAnswer` | 仅复用数据类型；玩法逻辑留学科内 |
| test | 7 个测试文件 | 同上 | 随被测代码 |

审计口径：「引用框架」不等于「使用框架玩法」。CH-13-a 逐项登记时，上表中「仅复用数据类型」的 5 个文件应标为「留在学科内」，不得写成「已迁移到框架」。

## 4. 对其他行的影响

- CH-04-b、CH-07-b、CH-09-a：无需共通改接口；可按 §2 开工（S-09-c 已完成）。
- CH-14-a 玩法分类：配对、出牌、下落选择登记为「模板（框架）」；选偏旁、句子填空、阅读登记为学科内玩法。
- S-09-h（总监验收首批框架）：语文侧无阻塞项。
