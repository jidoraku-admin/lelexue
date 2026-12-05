# 语文框架复用审计（CH-13-a，语文-44）

【开发｜语文｜#4】依据：0010、0039 裁-3/裁-4、`docs/architecture/shared/game-kit-chinese-audit.md`（S-09-e，PR #827）。核对基线：origin/main b5b1231（2026-12-05）。本文件只登记，不改代码。

## 1. 结论

- `apps/chinese` 现有 `shared/game_kit` 的 import 共 23 行，分布在 20 个文件（lib 11 个 12 行，test 9 个 11 行）。S-09-e 审核时为 16 处，之后新增了限时选择界面（CH-09-a）与相关测试，故数量增加。
- 真正使用框架引擎的只有一处：`ui/falling_page.dart` 挂载 `FallingChoiceEngine`（CH-09-a）；测试 `test/word_chain_rule_test.dart` 用 `CardPlayEngine` 验证接龙规则。
- 其余均为复用数据类型（`GameItem`、`GameAnswer`、`AnswerReporter`），或由适配层构造框架 Config；玩法逻辑留在学科内。符合 0010 第 3 条：框架不计分，语文自行计分。
- 无需改动代码，无需共通改接口。

## 2. 逐项登记

判定：**框架（引擎）**＝挂载框架引擎；**框架（配置）**＝构造框架 Config；**数据类型**＝只复用数据类型，玩法留学科内。

| 文件 | 使用的框架符号 | 判定 |
| --- | --- | --- |
| `lib/ui/falling_page.dart`（engines、game_kit） | `FallingChoiceEngine`、`FallingChoiceConfig`、`GameItem` | 框架（引擎） |
| `lib/domain/chinese_unit1_adapter.dart` | `MatchConfig`、`CardPlayConfig`、`FallingChoiceConfig`、`GameItem`、`GameCard`、`AnswerReporter` | 框架（配置） |
| `lib/domain/word_chain_rule.dart` | `CardPlayConfig`、`GameCard`、`GameItem`、`AnswerReporter` | 框架（配置）；超出「属性相同」的链规则在适配层（CH-07-a） |
| `lib/domain/match_session.dart` | `MatchConfig`、`GameItem`、`GameAnswer` | 框架（配置）；会话在学科内（S-09-e 认可） |
| `lib/ui/match_page.dart` | `MatchConfig`、`GameItem` | 框架（配置） |
| `lib/entry.dart` | `AnswerReporter` | 数据类型 |
| `lib/domain/radical_pick_adapter.dart` | `GameItem`、`AnswerReporter` | 数据类型，留学科内 |
| `lib/domain/radical_pick_session.dart` | `GameItem`、`GameAnswer`、`AnswerReporter` | 数据类型，留学科内 |
| `lib/domain/sentence_fill_adapter.dart` | `GameItem`、`AnswerReporter` | 数据类型，留学科内 |
| `lib/domain/sentence_fill_session.dart` | `GameItem`、`GameAnswer`、`AnswerReporter` | 数据类型，留学科内 |
| `lib/ui/reading_page.dart` | `GameAnswer`、`AnswerReporter` | 数据类型，留学科内 |
| `test/word_chain_rule_test.dart`（engines、game_kit） | `CardPlayEngine`、`GameAnswer` | 随被测代码（用引擎验证规则） |
| `test/` 其余 8 个文件（falling_page、match_page、match_session、radical_pick_page、radical_pick_session、sentence_fill、reading_page、chinese_unit1_adapter） | `GameAnswer`、`GameItem`、`FallingChoiceConfig` 等 | 随被测代码 |

## 3. 对下游的影响

- CH-14-a 玩法分类：配对、出牌（词语接龙）、下落选择（限时选择）登记为「模板（框架）」；偏旁选字、句中选词、阅读选择、举一反三登记为学科内玩法。
- 不得把「仅复用数据类型」的 5 个 lib 文件（radical_pick 两个、sentence_fill 两个、reading_page）写成「已迁移到框架」。
- 配对会话继续留在学科内，不要求迁移（S-09-e 第 1 节）。
