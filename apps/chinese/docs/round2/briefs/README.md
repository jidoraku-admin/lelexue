# 语文第二轮重做要求页索引（CH-83，#4601）

【开发｜语文｜#4172】依据：`docs/planning/round2-play-and-explain-2026-12-21.md` §3–4；格式取自 `docs/architecture/shared/game-brief-template.md`（S-62-a）；评估来源 `../assessment.md` §6。

| 编号 | 要求页 | 对应评估重做项 | 新增/复用模板 | 优先级 |
| --- | --- | --- | --- | --- |
| 01（试点，先写先做） | `01-char-split-build.md` | #1 汉字工坊、#3 偏旁选字 | 新增「字卡拆字拼字」 | 高 |
| 02 | `02-word-tile-drag.md` | #5 选词填空、选词迁移 | 新增「词卡拖拼」 | 高 |
| 03 | `03-word-tile-road.md` | #4 词语接龙 | 新增「词牌搭路」 | 中 |
| 04 | `04-pair-eliminate.md` | #2 字音配对、#6 找字 | 复用 01 的卡片组件，新增「配对消除」皮 | 中/低 |
| 05 | `05-passage-circle.md` | #7 阅读选择 | 新增「短文圈句」 | 低 |
| 06 | `06-dictation-stroke-compare.md` | #8 听写 | 复用学习关笔顺数据 | 低 |
| 07 | `07-explain-shorts.md` | 评估 §3、§7 | 讲解短片方向（私有库出片） | 与 01 并行 |

## 全部要求页共同的前提（各页不再重复）

1. 共通组件只用 `package:shared/widgets/widgets.dart` 与 `package:shared/game_kit/game_kit.dart` 已导出的（`LessonScaffold`、`LxButton`、`LxCard`、`ChoiceTile`、`FeedbackSheet`、`ResultScaffold`、`DragBuildView`、`Mascot`、`LxColors`），不自建同用途组件；外框一律 `LessonScaffold(subject: 'chinese', phase: 1)`（练）。
2. 题库：题目为契约 v1 JSON，用 `validateQuestion` 校验、`pickForSession(items, PickRule(...))` 抽题（同 seed 可复现）；题目模型共通（决定 0022），语文只填数据。
3. 上报：只用 `AnswerReporter = void Function(GameAnswer)`（`GameAnswer({itemId, correct, durationMs})`）；进度走既有 `mastery_publisher.dart` 与 `chinese_progress.dart`，不自建存储。
4. 分层照现有样板：`lib/domain/*_session.dart`（纯 Dart，规则、判定、上报，无 UI 依赖，可单测）+ `lib/ui/*_page.dart`（`StatefulWidget`，页面持有 session，随页面销毁；`setState` 驱动，不引入新状态管理包）。
5. 新课只改数据：差别只在 `assets/tongbian/g3a/*.json`；代码里不得写死某课的字、词、句（评审口径：新增一课只改数据即可上线，否则退回）。
6. 不累七条（0081）：一组约 5 分钟随时可停不丢进度；一屏一件事；无倒计时/扣血/公开排行；同题型连续不超 3 题；连续答错自动降档并提示；完成先肯定收获、断签不惩罚；遵守 0043。各页第 7 项只写本游戏特有的落实点。
7. 测试：`flutter analyze` 无告警；`flutter test` 全绿；每个 session 至少有规则测试 + 一份「换一份数据仍通过」的数据驱动测试。
8. 成长主线（§3.6）：产出（造出的字、接出的词、本课「一式」）的数据位先留字段，**接口签名由共通 S-62-c 先定**，语文只填数据；未定前不写接入代码。
9. 许可证：本批要求页**只借玩法类型**，不引入任何开源项目代码与美术，无需登记 `docs/third-party.md`；若私有库初稿想引入开源项目，须先在 #4255 登记许可证（MIT/Apache-2.0/BSD/MPL-2.0），否则不得合入。美术、角色只用原创角色（xiaoya、gugu、huahuajie、daqing-yeye，见 `assets/art/SOURCES.md`），不照搬任何商业游戏的名字、角色、美术、关卡。
10. 初稿代码只放 `apps/chinese/` 负责目录；学生数据不进模型；密钥不进仓库。
