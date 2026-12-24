# 共通玩法框架 game kit（接口 v0.1，已定稿）

> 负责：共通对话（#23）。依据：`docs/decisions/0010-shared-game-kit.md`（项目总监，2026-11-22）。
> 状态：v0.1 已定稿（总监 12/03，0030 第 2 条），接口可用（S-09-b，#1315）。接口见 `packages/shared/lib/game_kit/game_kit.dart`，规则引擎与单元测试见 `engines.dart`（PR #592）。

## 1. 范围

- **首批四个玩法**：配对、下落选择、出牌、猜测（0010 第 1 条）。
- **第二批候选**：拖拽搭建、排序。数学（#3）与物理（#5）已确认需要，化学（#6）已确认需要，语文（#72）的拖拽与排序列为第二批（项目总监 #72 留言，2026-11-22）。是否进入第二批，以项目总监汇总为准（0010 第 1 条，#25）。
- **不进入框架**：物理的预测交互（#5 项目总监裁定）、化学的装置正确性判断与安全提示、英语的语音与数据加载、各学科的题目内容与判题规则。

## 2. 框架边界（0010 第 3 条）

框架**只做**：

1. 接收通用题目条目：题干（主文本）、正确答案、干扰项、反馈文本。
2. 驱动玩法的界面骨架与规则（洗牌、命中与漏接、连对、回合、候选收窄）。
3. 上报作答的对错与用时（`GameAnswer`）。

框架**不做**：

- 不计分，不定义任何 `pointsFor…` 规则。
- 不调用语音（`SpeechPlayer`），不加载数据，不引用 `Word` 或任何学科类型。
- 不引用经验、掌握度与奖励规则（这些归共享游戏化，见 `gamification.md`）。

## 3. 对英语三个问题的共通侧回答（#7 留言）

1. **哪些可以直接抽出**：英语开发对话的分析（#7，2026-11-22 留言）与本草案一致。配对、下落选择、出牌可以抽出；猜测的引擎可以抽出，题库内容留在英语。
2. **`pointsForStreak` 归属**：留在英语适配层。理由：0010 第 3 条规定框架不计分；连击计分是英语的玩法数值。共享游戏化只接收事件（见 `gamification.md`），不接收局内分数。若英语需要把连击结果上报为跨学科奖励，应使用 `MasteryChanged` 等已定义事件，而不是新增局内分数字段。
3. **拖拽与排序**：英语当前没有需求，框架不为英语单独加入。

## 4. 玩法接口（概要）

| 玩法 | 框架输入 | 框架输出 | 框架内规则 | 学科适配层提供 |
| --- | --- | --- | --- | --- |
| 配对 | 成对条目（两段文本与同一 id） | 每次配对的 `GameAnswer` | 洗牌、配对判定、连对计数 | 条目来源、释义裁剪（如英语的 `shortMeaning`） |
| 下落选择 | 目标条目与干扰条目 | 每次点击的 `GameAnswer`，命中、漏接 | 下落、命中、漏接、生命 | 目标与干扰的选取规则 |
| 出牌 | 卡牌（带属性，如颜色）与起始牌 | 每次出牌的 `GameAnswer` | 属性匹配、回合、出牌顺序 | 卡牌属性的含义 |
| 猜测 | 候选集与可问的特征（由学科提供） | 每次提问与猜测的 `GameAnswer` | 候选收窄、猜中与失败判定 | 候选集与特征定义（如英语的长度、首字母） |

## 5. 对学科的约束

- 学科只写适配层：题目来源、条目映射、学科特殊规则。学科不重写玩法规则（0010 第 2 条）。
- 框架通过验证前（英语第一单元调通，且第二个单元的数据导入不改代码即可运行，0010 第 6 条），其他学科不采用。
- 框架的测试由共通负责；学科测试只覆盖内容与适配层。

## 6. 待确认

1. 第二批（拖拽搭建、排序）是否进入框架：由项目总监在 #25 汇总后决定。
2. 猜测玩法的特征定义是否需要统一的数据结构：英语与数学的特征类型差异较大，草案只定义接口，不定义特征库。
3. 英语抽取完成后的验收：由英语对话与项目总监确认。

## 8. 第二批玩法接口草案（拖拽搭建、排序，共通 v0.2，2026-11-30）

> 依据：#23 中项目总监 11-28 决定（F16：工坊关拖缆搭建、排序与光路拖缆，框架第二批纳入共通任务，排在首批之后，不阻塞首片）。
> 状态：草案，仅接口，无实现。实现待项目总监定稿并排期后开始；首批（配对、下落选择、出牌、猜测）未验收前不进入实现。

### 8.1 拖拽搭建（`DragBuild`）

- 框架输入：可放置槽位（`slots`，每个槽位含 id 与可接受的部件类型）、可拖动部件（`parts`，每个部件含 id、类型与可选的显示文本）、正确组合（`solution`，槽位 id 到部件 id 的映射）。
- 框架内规则：拖放、吸附、放置校验、撤回一步、完成判定。
- 框架输出：每次放置的 `GameAnswer`（`correct` 为该步是否正确）。
- 框架不做：搭建结果的物理或化学正确性判断。学科适配层提供"一个组合是否正确"的判定函数（例如光路是否经过焦点由物理自己判），框架只调用它。

```text
DragBuildConfig extends GameMechanicConfig {
  slots: List<DragSlot>          // id, acceptsKind
  parts: List<DragPart>          // id, kind, label?
  judge: (placements) -> bool    // 学科提供，框架只调用
}
```

### 8.2 排序（`SortOrder`）

- 框架输入：待排序条目（`items`，每项含 id 与显示文本），以及正确顺序（`expectedOrder`，id 列表）。
- 框架内规则：拖动换位、顺序校验、全部归位判定。
- 框架输出：每次提交顺序的 `GameAnswer`，并给出逐项是否在位。
- 框架不做：排序依据的学科含义（如按年代、按数值大小）。由学科在题目数据中给出 `expectedOrder`。

```text
SortConfig extends GameMechanicConfig {
  items: List<SortItem>          // id, label
  expectedOrder: List<String>    // 学科提供
}
```

### 8.3 与首批的关系

- 两个新玩法沿用 `GameMechanic.start / dispose` 与 `AnswerReporter`，不改变首批接口。
- 不计分，不引用经验或掌握度（同第 2 节）。
- 测试由共通负责；学科测试只覆盖题目数据与适配层。

### 8.4 待确认

1. 进入实现的时间：由项目总监在 #25 汇总后排期（当前首批尚未全部验收）。
2. 光路拖缆（物理）的 `judge` 函数形态，需物理对话确认是否满足 §8.1 的输入。

## 9. SortOrder 接口定义 v0.3（WBS S-21-a，2026-12-11）

> 依据：WBS S-21-a；需求来源：物理 PH-305（三态循环排序）、PH-603（测量步骤排序）、化学 F-02（实验步骤排序，含安全红线）；0010、0030 第 5 条解除、0075。
> 状态：接口定义，交审核泳道定稿后由 S-21 实现。本节取代 §8.2 的草案；§8.2 的输入与规则保留，只增补以下字段。
> 范围：只定义交互、判定与数据字段，不含实现。

### 9.1 配置与数据字段

```text
SortConfig extends GameMechanicConfig {
  id: String                     // 题目 id（上报 GameAnswer.itemId 用）
  items: List<SortItem>          // 3 至 8 项；SortItem { id, label, hint? }
  expectedOrder: List<String>    // 学科提供，id 列表，与 items 一一对应
  mode: SortMode                 // linear（默认）| cyclic
  groups?: List<List<String>>    // 可互换组：同组内的条目顺序不计对错（如两个互不依赖的称量）
  critical?: List<String>        // 关键条目 id（如化学安全红线步骤）；错位时单独上报
  lockCorrect: bool = false      // 提交后是否锁定已在位的条目（降低反复试错）
  shuffleSeed: int               // 初始乱序用固定种子，保证可复现
}

SortItem { id: String, label: String, hint?: String }
```

与题目模型对接：题目 `itemType = sequence`，答案 `{ order: string[] }`，`options` 的 `id` 与条目一一对应（question-model.md 第 72 行）。学科适配层把题目映射为 `SortConfig`；`mode`、`groups`、`critical` 放题目的 `extra` 字段，校验器（S-14-b）按下列规则检查。

### 9.2 交互

1. 拖动换位：长按条目拖到目标位置，松手落位。
2. 点选换位（无障碍与低龄兜底）：点第一项再点第二项，两项互换；键盘可用方向键移动、回车确认。与拖动并存，不得只做拖动。
3. 提交：有「检查」按钮，点了才判定；不做倒计时，不因超时扣分（0043、未成年人友好）。
4. 反馈：判定后每项显示在位或不在位；不在位项不直接给答案位置，只标记。`lockCorrect = true` 时在位项锁定，剩余项继续排。
5. 初始乱序：用 `shuffleSeed` 洗牌，且初始顺序不得等于正确顺序（含 `groups` 与 `cyclic` 的等价顺序）。
6. 重置：可随时回到初始乱序，不计错误。
7. 连续提交 3 次未全对后，可展示条目的 `hint`（有则显示），仍不显示答案；学科可通过配置关闭。

### 9.3 判定规则

- `linear`：第 i 个位置的条目 id 等于 `expectedOrder[i]` 即该项在位；`groups` 内的条目，只要位置落在该组占据的连续位置段内即视为在位。
- `cyclic`（如固态→液态→气态→固态的循环）：把 `expectedOrder` 当作环，提交顺序与其任意旋转相同即全对；不接受反向。逐项在位的判定以与提交顺序对齐程度最高的那个旋转为准。
- 全部在位即「完成」。`items` 与 `expectedOrder` 的 id 集合必须一致、不重复，否则 `start` 抛 `ArgumentError`。
- 框架不判断排序的学科含义，不读取 `label` 内容。

### 9.4 输出

每次提交上报一个 `GameAnswer`：`itemId = config.id`，`correct` 为本次是否全部在位，`durationMs` 为距上一次提交或开局的时间。逐项结果与关键项通过附加回调给出，不改变 `GameAnswer`：

```text
typedef SortResultReporter = void Function(SortResult r);
SortResult { attempt: int, inPlace: Map<String,bool>, misplacedCritical: List<String>, completed: bool }
```

- `misplacedCritical` 非空时，学科适配层负责展示安全提示（框架只给出 id，不写提示文案）。化学 F-02 以此对应安全红线（chemistry.md §3）。
- 不计分，不引用经验或掌握度；是否扣星、给几星由学科适配层按 `attempt` 决定。

### 9.5 与学科需求的对应

| 需求 | 用法 |
| --- | --- |
| 物理 PH-305 三态循环排序 | `mode = cyclic`；条目为物态与变化过程 |
| 物理 PH-603 测量步骤排序 | `linear`；互不依赖的步骤用 `groups` |
| 化学 F-02 实验步骤排序 | `linear`；安全相关步骤列入 `critical`，错位时由化学适配层展示提示 |
| 语文 #72 的排序（列第二批） | `linear`；语文如另有需求在 #23 提 |

### 9.6 测试与验收

- 单元测试由共通在 S-21 中写：线性与循环判定、`groups` 互换、非法配置、初始乱序不等于答案、`lockCorrect`、`critical` 上报、点选与拖动两种操作产生相同结果。
- 学科测试只覆盖题目数据与适配层。S-21-e 由总监验收泳道按本节逐项核对。

## 10. DragBuild 接口定义 v0.3（WBS S-20-a，2026-12-11）

> 依据：WBS S-20-a；需求来源：数学 MA-13（方块搭建）、化学 F-01（E2 装置组装，含安全红线）、物理 PH-405（光路拖拽）与工坊 PH-W2、PH-W3、PH-W5；0010、0030 第 5 条解除、0075。
> 状态：接口定义，交审核泳道定稿后由 S-20 实现。本节取代 §8.1 的草案；§8.1 的输入与规则保留，只增补以下字段。与 §9 SortOrder 共用 `GameMechanic`、`AnswerReporter` 与交互约束。
> 范围：只定义交互、判定与数据字段，不含实现。

### 10.1 配置与数据字段

```text
DragBuildConfig extends GameMechanicConfig {
  id: String                      // 题目 id（上报 GameAnswer.itemId 用）
  slots: List<DragSlot>           // DragSlot { id, acceptsKind: Set<String>, x, y, w, h }，1 至 12 个
  parts: List<DragPart>           // DragPart { id, kind, label?, hint?, reusable: bool = false }，不少于槽位数
  layout: BuildLayout             // free（槽位自由摆放，光路与装置图）| grid（行列网格，方块搭建）
  solution?: Map<String,String>   // 槽位 id → 部件 id；有唯一正解时由学科给出
  judge?: (Placements) -> JudgeResult   // 无唯一正解时由学科提供；solution 与 judge 至少给一个
  ordered: bool = false           // true 时放置顺序也计入判定（如装置装配顺序）
  checkMode: CheckMode            // onSubmit（默认）| onPlace（每次放置即判，用于光路等即时反馈）
  critical?: List<String>         // 关键槽位 id（如化学安全红线）；放错时单独上报
  lockCorrect: bool = false       // 判定后是否锁定已正确的槽位
  shuffleSeed: int                // 部件托盘的初始排列种子，保证可复现
}

Placements = Map<String,String>   // slotId → partId（空槽不出现）
JudgeResult { correct: bool, perSlot?: Map<String,bool> }
```

- `layout = grid` 时槽位以 `row`、`col` 取代 `x`、`y`，部件可重复使用（`reusable = true`）以支持方块搭建。
- 与题目模型对接：题目 `itemType = build`（新增，需随 S-14 校验器登记），答案 `{ placements: {slotId: partId} }`；学科适配层映射为 `DragBuildConfig`，`ordered`、`critical`、`layout` 放题目 `extra`，校验器检查 id 一致、`solution` 引用有效、`kind` 兼容。

### 10.2 交互

1. 拖放：长按部件拖到槽位，松手吸附；放到不兼容（`acceptsKind` 不含该部件 `kind`）的槽位时弹回托盘，不算错误。
2. 点选放置（无障碍与低龄兜底）：先点部件再点槽位；键盘用方向键与回车。与拖动并存，不得只做拖动。
3. 撤回：支持撤回上一步与「清空重来」，均不计错误。
4. 提交：`onSubmit` 模式有「检查」按钮，点了才判定；不做倒计时、不因超时扣分（0043、未成年人友好）。
5. 反馈：判定后每个槽位显示正确或不正确；不直接显示正确部件。`lockCorrect = true` 时已正确的槽位锁定。
6. 连续判定 3 次未全对后，可展示部件的 `hint`（有则显示），仍不显示答案；学科可关闭。
7. 部件托盘按 `shuffleSeed` 排列，初始摆放不得已构成正解。

### 10.3 判定规则

- 有 `solution` 且无 `judge`：框架逐槽比对；`ordered = true` 时再比对放置顺序与 `solution` 声明顺序是否一致。
- 有 `judge`：框架只调用并采信其返回；`perSlot` 缺省时只给整体对错，不逐槽标记。同时给出 `solution` 与 `judge` 时以 `judge` 为准。
- 空槽视为不正确；全部槽位正确即「完成」。
- 配置非法（id 重复、`solution` 引用不存在的槽位或部件、`kind` 不兼容、两者皆缺）时 `start` 抛 `ArgumentError`。
- 框架不判断搭建结果的物理或化学含义，不读取 `label` 内容（同 §8.1）。

### 10.4 输出

每次判定上报一个 `GameAnswer`：`itemId = config.id`，`correct` 为整体是否全对，`durationMs` 为距上一次判定或开局的时间。逐槽结果与关键项通过附加回调给出，不改变 `GameAnswer`：

```text
typedef BuildResultReporter = void Function(BuildResult r);
BuildResult { attempt: int, perSlot: Map<String,bool>?, wrongCritical: List<String>, completed: bool }
```

- `wrongCritical` 非空时，学科适配层负责展示安全提示（框架只给 id，不写文案）。化学 F-01 以此对应安全红线（chemistry.md §3）。
- 不计分，不引用经验或掌握度；星级由学科适配层按 `attempt` 决定。

### 10.5 与学科需求的对应

| 需求 | 用法 |
| --- | --- |
| 数学 MA-13 方块搭建 | `layout = grid`，部件 `reusable`，用 `judge` 判体积、视图等（数学自己判） |
| 化学 F-01 装置组装 | `free`，`ordered = true`，装配顺序错或安全相关槽位放错进 `wrongCritical` |
| 物理 PH-405 光路 | `free`，`judge` 由物理判光路是否过焦点（对应 §8.4 第 2 条，物理在 PH-RV-68 确认形态）；可用 `onPlace` |
| 物理工坊 PH-W2、W3、W5 | `free`，`solution` 或 `judge`，由物理适配层提供 |

### 10.6 测试与验收

- 单元测试由共通在 S-20 中写：`solution` 比对与 `ordered`、`judge` 采信、`kind` 不兼容弹回、非法配置、托盘初始不等于正解、`lockCorrect`、`critical` 上报、撤回与清空、点选与拖动结果一致、`onPlace` 模式。
- 学科测试只覆盖题目数据与适配层。S-20-e 由总监验收泳道按本节逐项核对。

## 11. 新游戏的「可单独拆出」写法（决定 0093，2026-12-24）

适用于之后新写的游戏，老游戏不动，在途 PR 不因此返工：

1. 一个游戏一个目录；页面构造只收「数据＋结果回调」，不 import 本科 `entry.dart`，不读全局状态。
2. 数据只经 JSON 与各科 `<科>_edition.dart` 的 assetPath 读取；资源放游戏自己的 assets 子目录并在 pubspec 单列。
3. 计分与进度只经 `packages/shared` 接口（结果回调、`ProgressStore`），不直接依赖本科 scoring 类。

「附 3 行 standalone main（本机存储、无登录）」作为验收，现在不排，真要单独发布某个游戏时再做。
