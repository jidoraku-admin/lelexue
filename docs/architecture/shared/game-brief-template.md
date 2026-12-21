# 游戏要求页模板（S-62-a，第二轮；负责：共通）

> 依据：docs/planning/round2-play-and-explain-2026-12-21.md §3、§3.5、§3.6；决定 0081（不累七条）、0082（只换数据）、0022（题目模型共通）。
> 用法：各科每个「重做清单」里的游戏，先按本模板写一页要求，再开发。签名取自 `packages/shared/lib` 当前代码（2026-12-21 读出），代码变化时以代码为准并回来更新本页。

## 1. 一页要求的固定格式（复制后逐项填）

```text
# <学科>-<游戏名>（要求页）
1. 玩法规则与动手怎么学会
   - 一句话玩法；一组约 5 分钟的流程；
   - 「动手才能学会」：哪个动作（摆/做/造/拖）本身就是知识，画面反馈是什么；
   - 评估表的操作式/做题式归类与趣味分（≤3 分才重做，写原分）。
2. 文件结构与类名
   - apps/<科目>/lib/<目录>/，列出文件与公开类名；适配层与界面分开；
   - 新课只改数据：数据文件路径与字段表（§3.5：模板 + 数据）。
3. 状态管理
   - 状态放哪个类、谁持有、怎样随页面销毁；进度写入走 progress_store，不自建存储。
4. 共通组件与题库接口签名
   - 用到的共通组件（本文 §2）与题库函数（本文 §3），逐项写调用方式；
   - 不得为同一用途重复造组件。需要共通没有的，先在 #4255 提需求。
5. 样板游戏
   - 第一单元先做一个样板；其余单元只换数据；写明样板课与验收口径。
6. 单元测试要求
   - 规则/判定/适配层测试；数据驱动测试（换一份数据仍通过）；
   - 附 flutter analyze / flutter test 完整输出与 head sha。
7. 不累七条（0081）逐条自查
   - 一组约 5 分钟随时可停不丢进度；一屏一件事；无倒计时/扣血/公开排行；
     同题型连续不超 3 题；连续答错自动降档并提示；完成先肯定收获、断签不惩罚；遵守 0043。
8. 改造来源与许可证
   - 玩法类型（消除/拼图/搭建/塔防/跑酷/物理搭建等）或开源项目名；
   - 开源项目须是允许商用的许可证（MIT、Apache-2.0、BSD、MPL-2.0 等），按本文 §4 登记；
   - 只借玩法类型，不照搬商业游戏的名字、角色、美术、关卡。
```

## 2. 共通组件真实签名（`packages/shared/lib/widgets/`，统一从 `widgets.dart` 导出）

| 组件 | 构造（节选） | 用途 |
| --- | --- | --- |
| `LxButton.primary / .secondary / .subject` | `label`, `onPressed`, `expand = true`（`.subject` 另有 `subject`） | 共通按钮 |
| `LxCard` | `child`, `onTap?`, `large`, `padding`, `color`, `gradient?`, `outlineColor?`, `outlineWidth` | 卡片 |
| `LessonScaffold` | `subject`, `title`, `onClose`, `body`, `phase`(0学/1练/2闯), `step`, `total`, `trailing?`, `feedback?` | 课内外框 |
| `ChoiceTile` | `subject`, `label`, `onTap`, `image?`, `state`(normal/selected/correct) | 选项 |
| `FeedbackSheet.correct / .explain` | `message`, `mascot?`（`.explain` 带讲解与继续） | 反馈面板 |
| `ResultScaffold` | `learnedNames`, `onPrimary`, `onGrowth`, `principle?`, `rewardLine?`, `primaryLabel`, `mascot?` | 结算页 |
| `LxEmptyState` | `message`, `illustration?`, `actionLabel?`, `onAction?` | 空状态 |
| `LessonProgressBar`、`LxStars`、`UnitTile`、`LxTextField`、`LxSkeleton` | 见 `lx_ui.dart` | 进度、星级、单元卡、输入、骨架 |
| `DragBuildView` | `engine`(DragBuildEngine), `submitLabel`, `undoLabel`, `clearLabel`, `onSubmitted?` | 拖拽搭建界面 |
| `SortOrderView` | `engine`(SortEngine), `submitLabel`, `resetLabel`, `onSubmitted?` | 排序界面 |
| `Mascot`、`RewardToast`、`RestHintBar`、`XpBar`、`LevelBadge`、`BadgeWall`、`CoinCounter` | 见各文件 | 乐乐、奖励、休息提示、经验、等级、徽章、积分 |

颜色与令牌：`LxColors`、`LxTheme`、`UiTokens`（视觉 v2，见 `ui-visual-v2.md`）。

## 3. 玩法框架与题库接口真实签名

玩法框架（`game_kit/game_kit.dart`、`engines.dart`；详见 `game-kit.md`）：

- `GameAnswer({itemId, correct, durationMs})`，`AnswerReporter = void Function(GameAnswer)`；框架不计分。
- 配置：`MatchConfig({onAnswer, pairs})`、`FallingChoiceConfig`、`CardPlayConfig`、`GuessConfig`、
  `DragBuildConfig({onAnswer, onResult?, id, slots, parts, layout, solution?, judge?, ordered, checkMode, critical, lockCorrect, allowHints, shuffleSeed})`、
  `SortConfig({onAnswer, id, items, expectedOrder, shuffleSeed, mode, groups, critical, lockCorrect, allowHints, onResult?})`。
- 引擎：`MatchEngine`、`FallingChoiceEngine`、`CardPlayEngine`、`GuessEngine`、`DragBuildEngine`、`SortEngine`；入口 `GameMechanic.start(config)` / `dispose()`。

题库（`question/`，题目为契约 v1 JSON，`Map<String, dynamic>`；见 `question-model.md`、`question-bank.md`）：

- `QuestionFilter({stage, grade, volume, unit, knowledgePoint, itemType, level, status = 'published'})`。
- `QuestionPage searchQuestions(List<Map<String,dynamic>> items, QuestionFilter filter, {int page = 0, int pageSize = 20})`。
- `List<ItemRef> pickForSession(List<Map<String,dynamic>> items, PickRule rule)`；`PickRule({stage, grade, unit, knowledgePoints, minDifficulty = 1, maxDifficulty = 5, level, itemType, count = 10, seed = 0})`；`ItemRef(subject, id, version)`，同一 seed 结果可复现。
- `List<QuestionIssue> validateQuestion(Map<String,dynamic> q, {ItemTypeRegistry? registry, Set<String>? assetIds})`；`ItemTypeRegistry = Map<String,String>`。

## 4. docs/third-party.md 登记格式

文件由首个要借用开源项目的游戏要求页在其 PR 中创建，每个项目一行表格：

```text
| 项目 | 许可证 | 来源（仓库/版本/提交） | 署名（版权行原文） | 借用了什么 | 使用的游戏（要求页路径） |
```

规则：只登记允许商用的许可证；GPL/AGPL/CC-NC/无许可证的一律不用；保留原版权与许可证文本（放 `apps/<科目>/THIRD_PARTY/<项目>/`），应用内「关于」页展示署名；只借玩法类型而不抄代码、美术的，可不登记，但要求页第 8 项仍须写明。

> 关于 `docs/third-party.md` 本身：它不在 docs/ownership.md 已登记的共通范围内，本 PR 只定格式，不创建该文件；首个登记项目的 PR 创建时同时补登 ownership（共通负责）。

## 5. 审核口径（S-43-93）

字段齐全；签名与代码一致；许可证只限允许商用；不含密钥与学生数据。
