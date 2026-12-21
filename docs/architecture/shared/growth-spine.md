# 成长主线 growth-spine（共通 v0.1 设计稿）

- 负责：共通对话（#4255）｜泳道：共通-206｜行：S-62-c｜工作 issue：#4592
- 状态：v0.1 设计稿，待审核泳道审核（S-43-95）。只写文档，不改代码；实现行在审核通过后由总监追加。
- 依据：`docs/planning/round2-play-and-explain-2026-12-21.md` §3.6、§3.6.1、§3.6.1.1、§3.6.1.2、§3.6.2（期末大考与期末奖励见 §3.6.1.3，随 PR #4586 合并；产品名见 §3.6.1.4，保持「乐乐学」）；决定 0022、0027、0006、0081、0082。
- 对照的真实代码（`packages/shared/lib`，2026-12-21 main）：`core/mastery_changed.dart`、`gamification/gm.dart`、`gamification/gm_impl.dart`、`growth/growth_summary.dart`、`progress/progress_store.dart`、`question/question_query.dart`、`game_kit/game_kit.dart`、`widgets/{xp_bar,level_badge,badge_wall,reward_toast,mascot}.dart`。

## 0. 一页结论

1. **一条主线，三本账**：成果（做成了什么）→ 道具/能力（得到什么）→ 解锁（能玩什么）。各游戏只做两件事：**报成果**、**读能力**。
2. **一条跨册跨年级的长阶梯**：每科一条，称号童生→秀才→举人→进士→翰林→博士（对应小学→初中→高中→本科→硕士→博士），每个称号内按册分小段，只加不扣、不重排；首页另显「五科综合」。
3. **全部数据驱动**：段位表、册表、装备/招式表、能力表、解锁表、束带表、形象部件库、考场规则、古籍页、结业奖励都是 JSON 数据；新册、新年级、新版本只追加数据，不改代码（0082）。
4. **账本不重算**：段位由「已发放的账本」决定，不由阈值反推；所以追加数据永远不会让谁掉段（0081）。
5. **不新增个人信息**：形象只从原创预设部件选；不上传照片、不填真实姓名（0006）。
6. **不造第二套经验**：经验、等级仍由各科 `XpProvider` 给（0022）；成长主线不新增经验，只新增「功力」账本，二者并存、互不替代（§2.3）。

## 1. 与现有文档的关系

| 现有文档/代码 | 关系 | 本文怎么用 |
| --- | --- | --- |
| `gamification.md`（GM：经验、徽章、积分） | 保留，不改接口 | GM 继续消费 `MasteryChanged`；成长主线**同样订阅** `MasteryChanged`，另外多收「考场成果」（§4.2）。GM 的 `consume/getProgress/listBadges` 不变 |
| `badge-rules.md` | 保留 | 升段、结业、古籍集齐可作为新的徽章触发源；当前 `BadgeRule` 只认 `MasteryChanged`（`gm_impl.dart` 的 `BadgeCondition`），要新增触发类型须改 badge-rules 版本，另排实现行（§9），本文不改 |
| `points-rules.md` | 保留 | 积分仍只来自 `MasteryChanged`；功力不产生积分，不兑换任何东西 |
| `growth-page.md`（成长一页） | 并入 | 成长一页读 `GrowthSummary`（已有）并加「段位卡」「古籍册」「形象」三块，数据只读自本文账本；孩子视图、家长视图继续同源 |
| `progress-store.md` | 复用 | 账本存放用 `ProgressStorage`，键 `<subject>.<userId>.growth`（`ProgressKey` 已校验 scope 与 userId，见 §8） |
| `question-bank.md`、`question-model.md` | 不动 | 考场题目来自 `pickForSession`（§5.4），题库不新增字段 |
| `badge-rules` 的 `displayName` 红线 | 沿用 | 称号、束带、秘籍文案不得写考试成绩、不保证提分 |
| `ui-visual-v2.md` | 视觉依据 | 段位卡、束带、学府场景遵守 v2 令牌与「不累」七条 |

**「并入已有的」落地口径**：

| 已有 | 并入方式 |
| --- | --- |
| 经验条 `XpBar` | 在学科页改显「本册修为」（册内功力 ÷ 册功力预算），仍用 `XpBar(current,total,label)`；各科原有经验数值继续存在，只是不再作为首页主进度 |
| 等级 `LevelBadge(level)` | 孩子可见的「等级」改由段位表示；`LevelBadge` 的 `level` 取本科累计段数（≥1，见 §6.1），新增 `RankBadge`（§9）显示称号；学科内部经验等级不删 |
| 徽章墙 `BadgeWall` | 不变，仍读 `GM.listBadges`；升段、结业类徽章等 §9 触发源就绪后追加 |
| 星级（1★ 识别、2★ 应用、3★ 迁移，`MasteryChanged.level`） | 星级即「该知识点装备的品阶」：1★ 得装备，2★ 升级，3★ 满级（§4.1） |

## 2. 术语与三条账

### 2.1 术语（书院赶考外壳，主题数据，可换）

| 结构元素 | 默认主题叫法 | 数据位置 |
| --- | --- | --- |
| 长阶梯上的一格 | 段（称号内的小段） | `rank-ladder.json` |
| 册内进度 | 修为（册内功力） | 册表 |
| 知识点 | 装备（物件）或招式（动作） | `gear-table.json` |
| 单元考场 | 赶考（单元测试） | `exam-rules.json` |
| 期末大考 | 结业大考 | `exam-rules.json` |
| 收集 | 古籍页 → 秘籍 | `codex-pages.json` |
| 腰带 | 束带 | `belt-table.json` |
| 形象 | 书院学子（原创卡通） | `avatar-parts.json` |
| 称号场景 | 学府（蒙馆、县学、府学、国子监、翰林院、太学） | `theme.json` |

外壳只在 `theme.json` 里出现；代码与规则表只引用稳定的 id，不引用叫法（0082）。产品名保持「乐乐学」，首页不出现「书院赶考」字样（§3.6.1.4）。

### 2.2 三条账（用户级，只增不减）

| 账 | 记什么 | 键 | 只增不减的保证 |
| --- | --- | --- | --- |
| 成果账 `achievements` | 每个成果一条：`achievementId`、类型、科、时间 | `achievementId` 唯一 | 同 id 重复上报忽略；没有删除接口 |
| 物件账 `grants` | 装备、招式、古籍页、秘籍、束带、形象部件、特别荣誉的发放记录 | `(userId, grantId)` 唯一 | 没有收回接口；数据表删除某物件时账本里保留，展示层兜底（§8.4） |
| 段位账 `rankLedger` | 每册结业发放的段：`(subject, volumeId, segmentNo)` | 同上唯一 | 段位**读自账本**，不由功力阈值反推 |

三条账同一个存储位置、同一个用户键，用 `ProgressStorage`（`progress_store.dart`）序列化为 JSON，键为 `ProgressKey(subject, userId, scope: 'growth')`；跨科汇总在内存里合并，不另存。

### 2.3 功力与经验的分工（0022、0027）

- **经验 xp**：仍由各科 `XpProvider` 决定，仍进 `GM.getProgress`；成长主线不读、不改、不新增。
- **功力**：成长主线的「册内进度」，只来自**单元考场通过**与**结业大考通过**，在表里给定数值，各科自己填（各科定自己的涨幅）。
- **段**：只在**结业大考通过**时一次发放本册的几段。
- 功力不产生积分、不兑换、不排名，只用于显示「本册修为」和判定「可以报名结业大考」。

## 3. 数据文件总览（共通定格式，各科填表）

放在各科自己的资源目录（数学例：`apps/math/assets/pep/g3a/growth/`），共通在 `packages/shared` 提供读取与校验。**共通只给格式与校验，不写任何一科的内容**。

| 文件 | 谁填 | 作用 |
| --- | --- | --- |
| `rank-ladder.json` | 共通（称号、学府、束带材质）；各科只在 `volumes` 里追加本科的册 | 称号表与册表（§6） |
| `gear-table.json` | 各科 | 知识点→装备/招式（§4.1） |
| `ability-table.json` | 各科 | 装备/招式→能力（§4.3） |
| `unlock-table.json` | 各科 | 能力→解锁的玩法/关卡（§4.4） |
| `exam-rules.json` | 各科 | 单元考场与结业大考规则（§5） |
| `codex-pages.json` | 各科 | 古籍页与秘籍（§7） |
| `belt-table.json` | 共通 | 称号→束带材质与色阶（§8.1） |
| `avatar-parts.json` | 共通（部件库）；各科可追加科专属部件 | 形象部件与挂点（§8.2、§8.3） |
| `theme.json` | 共通 | 外壳叫法与学府场景（§2.1） |

共同规则：

- 顶层必有 `schema`（整数，从 1 起）、`subject`（`SubjectCode.wireName`）、`edition`、`volume`，与目录 `catalog.json` 的字段同名同义（数学目录已有 `edition: pep`、`volume: g3a`、`kpPrefix`）。
- 所有 id 全小写，只含字母、数字、点、下划线，一经发布不改名；改名视为新条目，旧条目保留（同 badge-rules §6.1）。
- 规则表只引用 id；表里不出现学生信息。
- **只追加**：新册、新年级、新版本只新增文件或在数组末尾追加；校验器拒绝删除或改写已发布条目的 id、数值（发布快照比对）。

## 4. 成果→道具/能力→解锁

### 4.1 装备/招式表 `gear-table.json`

```json
{
  "schema": 1, "subject": "math", "edition": "pep", "volume": "g3a",
  "gear": [
    {
      "gearId": "math.g3a.g.u01.k001",
      "knowledgePointId": "math.g3.v1.u01.k001",
      "kind": "gear",                    // gear=装备（物件）| move=招式（动作）
      "slot": "hand",                    // 穿戴挂点，见 §8.3；move 无 slot
      "tiers": [                         // 对应 MasteryChanged.level：1★ 得、2★ 升级、3★ 满级
        {"level": 1, "name": "俯观镜", "art": "growth/art/g_u01_k001_t1.svg"},
        {"level": 2, "name": "俯观镜·精", "art": "growth/art/g_u01_k001_t2.svg"}
      ],
      "usableInGames": ["match_viewpoint", "observe_choice"]
    }
  ]
}
```

- **产出规则**：收到 `MasteryChanged(subject, knowledgePointId, level)` 时，按 `knowledgePointId` 查表；`level` 对应哪一档就发哪一档，**同一装备只升不降**（先到 2★ 再收到 1★ 的迟到事件忽略，与 `GrowthSummary.build` 取最高 level 的口径一致）。
- 只写已上线的星级；只声明 1★ 的知识点只有一档（数学第一单元现状，见 `docs/data/math-g3-unit01-knowledge-points.json` 的 `level: 1`）。
- 装备名、招式名原创，不借用任何小说、游戏、影视的名称（§3.6.2）。
- 规则校验：每个 `knowledgePointId` 必须能在该科内容包的知识点清单里找到（防止写死不存在的知识点）；`name` 为空、`art` 文件缺失都不通过。

### 4.2 成果类型与接口（游戏只做两件事）

成果只有四种，**不为某个游戏新增类型**：

| `kind` | 含义 | 来源 | 产出什么 |
| --- | --- | --- | --- |
| `mastery` | 知识点达到某星级 | 即现有 `MasteryChanged`，**不新建事件**，由数据平台发布 | 装备/招式、能力（§4.1、§4.3） |
| `unitExam` | 单元考场通过 | 学科考场页上报 | 本册功力、古籍页（§5、§7） |
| `volumeFinal` | 结业大考通过 | 学科考场页上报 | 升段、结业文书、专属装扮、秘籍（§5.3、§7.3） |
| `material` | 游戏里得到的材料（造出的字、做出的试剂、拼出的单词等） | 游戏上报 | 背包材料（§4.5） |

接口（Dart 签名，沿用 `GM` 的风格：抽象类 + 幂等 + `UserId`/`SubjectCode` 复用 `core`）：

```dart
/// 成果：游戏与考场只通过它向主线报。achievementId 为幂等键。
class Achievement {
  Achievement({required this.achievementId, required this.userId,
    required this.subject, required this.kind, required this.refId,
    required this.achievedAt, this.detail = const {}});
  final String achievementId;   // 幂等键，格式见下
  final UserId userId;
  final SubjectCode subject;
  final AchievementKind kind;   // mastery | unitExam | volumeFinal | material
  final String refId;           // knowledgePointId / unitId / volumeId / materialId
  final DateTime achievedAt;    // 必须 UTC（同 MasteryChanged）
  final Map<String, Object?> detail; // 如 unitExam 的 {correct, total}；不得放个人信息
}

/// 报告结果。duplicate=true 时不含任何增量（同 GameResult 的约束）。
class GrowthOutcome {
  final String achievementId;
  final bool duplicate;
  final List<Grant> newGrants;        // 新得的装备、招式、古籍页、秘籍、束带、部件、荣誉
  final List<SegmentGrant> newSegments; // 本次发放的段（结业大考才有）
  final RankChange? rankChange;       // 称号变化（入学仪式用）
}

abstract class GrowthSpine {
  /// 报成果。幂等：同 achievementId 重复投递不重复发放。
  Future<GrowthOutcome> report(Achievement a);

  /// 读能力：某科当前可用能力集合（§4.3）。游戏只读，不写。
  Future<Set<String>> abilities(UserId userId, SubjectCode subject);

  /// 读背包（装备、材料、古籍、秘籍）。
  Future<Backpack> backpack(UserId userId, {SubjectCode? subject});

  /// 读段位。subject 为空表示「五科综合」。
  Future<RankState> rank(UserId userId, {SubjectCode? subject});

  /// 读已解锁的玩法 id（§4.4）。
  Future<Set<String>> unlocked(UserId userId, SubjectCode subject);
}
```

- `achievementId` 格式：`<kind>:<userId编码>:<refId>[:<序号>]`；`mastery` 沿用数据平台已定的 `eventId`（`<subject>:<userId>:<knowledgePointId>:<level>`，gamification §3.1），**共通不另生成**；`unitExam`、`volumeFinal` 通过一次只算首次通过：`unitExam:<u>:<unitId>`，`volumeFinal:<u>:<volumeId>`（重考通过不重复发放）；`material` 带序号 `:<n>`，由游戏侧生成并保证稳定（同一次操作重试得同一 id）。`userId` 编码复用 `ProgressKey.encodeUserId`。
- **谁是 `report` 的调用者**：`mastery` 由事件订阅接线调用（与 `GM.consume` 同一处接线，不要游戏自己调两次）；`unitExam`、`volumeFinal`、`material` 由学科游戏/考场页调用。
- **各游戏接入的最小要求**：每个游戏在设计页声明三项即可——①产出什么成果（kind + refId）；②读取什么能力（能力 id 或「无」）；③随课程怎样累积（对应哪张表的哪一行）。没有第四项。不满足「只读 `abilities`、只写 `report`」的游戏接入不通过审核。
- 学生数据只在本机与学生令牌范围内流转；`Achievement.detail` 不得放姓名、年级班级、学校、设备号（0006）。

### 4.3 能力表 `ability-table.json`

```json
{
  "schema": 1, "subject": "math", "edition": "pep", "volume": "g3a",
  "abilities": [
    {
      "abilityId": "math.view.top",
      "name": "能从上面看",
      "requires": [{"gearId": "math.g3a.g.u01.k001", "minLevel": 1}],
      "mode": "all"                     // all=全部满足 | any=任一满足
    }
  ]
}
```

能力＝「学会了某几个知识点」的命名组合，由装备（及星级）推出，**读时计算，不单独存**（账本里只有装备，保证不会与装备不一致）。

### 4.4 解锁表 `unlock-table.json`

```json
{
  "schema": 1, "subject": "math", "edition": "pep", "volume": "g3a",
  "unlocks": [
    {
      "unlockId": "math.g3a.u.u01.build",
      "kind": "game",                   // game=整个玩法 | stage=更深一层关卡 | mode=玩法里的新模式
      "target": "build",                // catalog.json 里 stepFiles 的键或 allowedGames 的名称
      "requiresAbilities": ["math.view.top"],
      "requiresRank": null              // 可选：{"titleId": "tongsheng", "minSegments": 1}
    }
  ]
}
```

- `target` 必须能在该科目录里找到；校验器检查。
- **解锁只加不收**：条件一旦满足即进物件账（`grants` 里 `type: unlock`），之后不再重算；这是「账本不重算」（§0 第 4 条）在解锁上的体现。
- 与现有 `unlockLevel`（`catalog.json` 每单元有 `unlockLevel: 1`）的关系：`unlockLevel` 是原有「按单元序号解锁」的字段，保持不变；`unlock-table.json` 只管**新增的能力解锁**。两者并存，已有单元的进入方式不变（不重做已有学习路径，改变学习路径属中事，见 CLAUDE.md 决定分级）。
- 测试环境的「全部解锁开关」（S-45-z）覆盖本表，只在测试构建有效。

### 4.5 背包与材料

- `Backpack` 分四格：装备/招式（来自 `gear`）、材料、古籍页、秘籍。
- **材料**：游戏里得到、供后续玩法当原料的东西（例：语文造出的字、化学做出的试剂）。材料表由各科在 `ability-table.json` 旁追加 `materials`（`materialId`、名称、图、`stackable`、`usedBy: [gameId]`）。
- **材料只增不扣**（0081）：玩法「使用」材料，只是读取并展示、不消耗；需要「用掉」的玩法一律改成「放入、可取回」，不做损失。这样没有「用错了丢东西」的挫败。
- 背包上限不做；没有过期。

## 5. 考场：单元考场与结业大考

### 5.1 硬条件（与外壳无关，§3.6.2）

1. 每个单元学完必须进考场考一次，通过才晋级本册进度；
2. 与原创考官/守关者用知识「切磋」，答对即出招，没有血腥与伤害画面；
3. **不和其他孩子对战、不排名、不攀比**；
4. **不计时、不催**；失败可「重修再考」，不掉级、不丢装备，结果页提示「回去温习哪一式」（按答错题的 `knowledgePointId` 反查装备/招式名）；
5. 题目来自本单元题库（共通题目模型，0022），按知识点抽样覆盖。

### 5.2 规则表 `exam-rules.json`

```json
{
  "schema": 1, "subject": "math", "edition": "pep", "volume": "g3a",
  "unitExam": {
    "default": {"perKp": 1, "minTotal": 5, "passRatio": 0.67, "retake": "unlimited", "reseed": true},
    "overrides": {"u01": {"examiner": "math.examiner.shishi"}}
  },
  "volumeFinal": {
    "total": 20, "coverUnits": "all", "minPerKp": 1,
    "passRatio": 0.7, "retake": "unlimited", "reseed": true,
    "requiresUnitExams": "all"
  }
}
```

字段含义：

| 字段 | 含义 | 说明 |
| --- | --- | --- |
| `perKp` | 每个知识点抽几题 | 单元考场按知识点抽样，保证覆盖 |
| `minTotal` | 最少题数 | 知识点少的单元补足到此数 |
| `passRatio` | 过关线（答对比例） | 通过判定用 `correct >= ceil(total × passRatio)` |
| `retake` | 重考规则 | `unlimited`（默认且唯一允许的取值）；表里允许将来加「冷却」之类，但校验器本版只接受 `unlimited`，避免催与限（0081） |
| `reseed` | 重考换题 | 用不同 `seed` 再抽，尽量不重复上次的题 |
| `requiresUnitExams` | 报名结业大考的前置 | `all`＝本册全部单元考场已通过 |
| `examiner` | 考官形象 id | 原创形象，主题数据，不展开情节 |

过关线、题数是默认值、可调（小事，各科自行决定，在 PR 描述写一句即可）。

### 5.3 抽题与判定（对照真实题库接口）

题库真实接口：`pickForSession(List<Map<String,dynamic>> items, PickRule rule) -> List<ItemRef>`（`question_query.dart`）。`PickRule` 有 `unit`、`knowledgePoints`、`count`、`seed`，但**没有「每个知识点至少一题」的选项**。所以覆盖由考场层组合实现，不改题库：

```text
unitExam 抽题 = ∪ over kp in 本单元知识点:
    pickForSession(items, PickRule(unit: u, knowledgePoints: [kp], count: perKp, seed: seed + hash(kp)))
  若总题数 < minTotal，用 PickRule(unit: u, count: minTotal - 已选, seed: seed + 1) 补足（去重）

volumeFinal 抽题 = 对本册每个知识点 minPerKp 题（同上），再按各单元知识点占比补到 total
```

- 只读、确定性（固定 `seed`）：同一次考试同一 `seed` 可复现，便于测试与回放；重考时 `seed` 递增（`reseed`）。
- 答题结果是否正确由各科考场页判定，**主线只收到汇总**：`detail: {correct, total, wrongKps: [knowledgePointId…]}`；`wrongKps` 只用于结果页「回去温习哪一式」，不上传、不存账本（账本里只存首次通过的事实）。
- 通过后上报：`Achievement(kind: unitExam, refId: unitId)`；`volumeFinal` 同理。**失败不上报**（没有失败成果，也就没有任何扣减的入口）。

### 5.4 单元考场的结果（对账本）

通过 `unitExam` → ① 册内功力 `+unitGain`（§6.2）；② 发放本单元古籍页（§7）；③ 若装备已满足，解锁条件重判（§4.4）。**重考通过同一单元不重复发放**（`achievementId` 唯一）。

### 5.5 结业大考的结果

通过 `volumeFinal` → 一次性发放（§3.6.1.3，PR #4586）：

1. **升段**：本册应得的几段（`finishSegments`）写入 `rankLedger`；
2. **结业文书**（§7.4）；
3. **专属装扮**：本册一件形象服饰/配饰（§8.2 的 `unlock.volumeFinal`）；
4. **秘籍**：把本册沿途古籍页装订成一本，进背包（§7.3）；
5. 若本册结业使该科首次得到某称号的段，则称号变化 → 入学仪式（换学府场景、换束带，§6.4）；
6. 若本册所有单元考场均**首次通过**，加授「特别荣誉」（状元，§6.5）。

未通过大考不影响已得的升段、古籍、装备；可重考，不掉级。

## 6. 长阶梯与段位表

### 6.1 设计要点（本节回答：段位怎样计、怎样只追加）

- 每科一条阶梯。**段位由账本决定**：科内累计段数 = `rankLedger` 里该科发放的段总数；称号 = 已结业册中所属称号**最高**的那个；称号内第几段 = 该称号下该科累计的段数。显示「秀才·四段」。
- **为什么不用阈值反推**：若按「总功力 ≥ 某阈值」算段，追加低年级册（把新数据插进阶梯前段）会改变别人阈值、可能让人掉段。账本方案下追加数据只是多了一种「可发放的段」，已发的段不动，**永远不重排、不降**（0081）。
- 孩子可能从高年级入学（物理从八年级、化学从九年级起）：他们的第一册结业即得「秀才」段，不需要先学完「童生」；这是预期行为（§6.3）。
- `LevelBadge(level)` 的 `level` 取该科累计段数（≥1；0 段时显示「入学」徽，不调用 `LevelBadge`）。

### 6.2 称号表与册表 `rank-ladder.json`

```json
{
  "schema": 1,
  "titles": [
    {"titleId": "tongsheng", "order": 1, "name": "童生", "stage": "primary",  "degree": "小学",   "academy": "mengguan", "powerPerSegment": 100},
    {"titleId": "xiucai",    "order": 2, "name": "秀才", "stage": "junior",   "degree": "初中",   "academy": "xianxue",  "powerPerSegment": 120},
    {"titleId": "juren",     "order": 3, "name": "举人", "stage": "senior",   "degree": "高中",   "academy": "fuxue",    "powerPerSegment": 140},
    {"titleId": "jinshi",    "order": 4, "name": "进士", "stage": "bachelor", "degree": "本科",   "academy": "guozijian","powerPerSegment": 160, "reserved": true},
    {"titleId": "hanlin",    "order": 5, "name": "翰林", "stage": "master",   "degree": "硕士",   "academy": "hanlinyuan","powerPerSegment": 180, "reserved": true},
    {"titleId": "boshi",     "order": 6, "name": "博士", "stage": "doctor",   "degree": "博士",   "academy": "taixue",   "powerPerSegment": 200, "reserved": true, "summit": true}
  ],
  "volumes": [
    {
      "volumeId": "math.pep.g3a", "subject": "math", "edition": "pep", "grade": 3, "term": "a",
      "titleId": "tongsheng", "finishSegments": 3,
      "unitGains": {"u01": 40, "u02": 35, "u03": 30, "u04": 40, "u05": 35, "u06": 40, "u07": 35},
      "finishBonus": 45
    }
  ]
}
```

规则（校验器强制）：

- `titles`：`order` 连续、`titleId` 唯一；`reserved: true` 的称号没有任何册时只占位，**界面不显示**（避免空壳）。**追加称号只能追加在末尾**，已有称号的 `order` 永不改。
- `volumes`（册表）：每个 `volumeId` 唯一；`titleId` 引用 `titles`；`finishSegments ≥ 1`；`finishBonus ≥ 0`。
- **册功力预算**：`budget = finishSegments × powerPerSegment`（称号的 `powerPerSegment`）。校验：`Σ unitGains + finishBonus == budget`。上例 `3 × 100 = 300`，`40+35+30+40+35+40+35 = 255`，`255 + 45 = 300` ✔。
- 单元涨幅 `unitGains`、`finishBonus` 由各科填（各科定自己的涨幅，0022、0027），共通只校验预算相等与非负。
- 称号 `powerPerSegment`、段数默认值（三、四…）是**默认数据，可调**；调整须在表里改并走审核，**已发布册的数值不改**（只追加）。
- 「小段数」不预设上限：称号内小段随册追加而增，界面只显示「第 n 段」，不显示「共 N 段」（避免未上线内容变成缺口，同 growth-page §3 的口径）。已上线册的 `finishSegments` 默认值：每册 3 段（童生）、4 段（秀才）、5 段（举人），进士以上预留；这些数字是起点默认，各科可调。

### 6.3 现有五科的册映射（写明）

| 科 | 现有册 | `grade/term` | 称号 | 说明 |
| --- | --- | --- | --- | --- |
| 英语 | 人教版 PEP 三年级上（`volumeId` 以英语目录为准，约定 `english.pep.g3a`） | 3 / a | 童生 | 小学 |
| 数学 | 人教版 三年级上（`math.pep.g3a`） | 3 / a | 童生 | 小学；样例见 §10 |
| 语文 | 三年级上（`volumeId` 以语文目录为准） | 3 / a | 童生 | 小学 |
| 物理 | 八年级上（目录 `apps/physics/assets/pep/g8a`，约定 `physics.pep.g8a`） | 8 / a | 秀才 | 初中；入学即在秀才段，不要求先学童生 |
| 化学 | 九年级上（`volumeId` 以化学目录为准，约定 `chemistry.pep.g9a`） | 9 / a | 秀才 | 初中；同上 |

- `volumeId` 格式 `<subject>.<edition>.g<grade><term>`（`edition` 沿用各科 `catalog.json` 已有字段；数学、物理目录已有，英语、语文、化学以各自目录为准，缺字段的由各科建表时补，格式不变）；
- 学段到称号的映射写在 `titles.stage`（`primary / junior / senior / bachelor / master / doctor`），册表只引用 `titleId`，**册落在哪个称号由册表数据定**，不在代码里按年级算。八、九年级落「秀才」是数据（`titleId: xiucai`），将来学制（如五四制）不同时只改数据。
- 举人以上、高中内容目前没有册；高三学完＝中举，是本产品目前内容能到的最高称号；进士、翰林、博士只留占位。

### 6.4 升段与称号变化

`GrowthOutcome.rankChange`：

```text
RankChange { subject, fromTitleId?, toTitleId, segmentsAdded, firstTimeInTitle: bool }
```

- `firstTimeInTitle == true`（该科首次得到该称号的段）→ 客户端演出「入学」仪式：换学府场景（`theme.json` 里 `academy` 对应的场景）、换束带（§8.1）；
- 同称号内只涨段：只弹 `RewardToast`（`message` 为「升到某称号第 n 段」，每日弹窗上限沿用 badge-rules §6.3 的配置）。

### 6.5 特别荣誉（状元）

- 不在阶梯上，不影响段位；是物件账里的 `type: honor`，可叠加授予，只加不扣。
- 样例规则：「某册所有单元考场一次通过」→ `honor.zhuangyuan.<volumeId>`。规则在 `exam-rules.json` 的 `honors` 里以表达式 id 给出（本版只定义「一次通过」与「集齐古籍」两种固定条件，新增条件码属中事，由总监决定，同 badge-rules §6.2）。
- 判定需要「首次通过次数」，因此 `unitExam` 的 `detail` 须带 `attempt`（第几次考，整数），账本只记**是否首次即通过**这一布尔，不记每次分数（不存学生的失败记录）。

### 6.6 五科综合与「博士」归属（设计选项与建议）

规划文档把「一科到顶即该科博士，还是五科合起来才算总博士」留给本文给建议。

| 选项 | 内容 | 利 | 弊 |
| --- | --- | --- | --- |
| A | 总称号 = 五科累计段数之和，对照一张「综合表」 | 简单；物理、化学低年级也推进 | 偏科也能「综合博士」 |
| B | 各科自己到顶得该科博士；总博士须**五科都到顶** | 登顶含金量高；符合「博士才算登顶」 | 短期不可达（内容远景） |
| C（建议） | **A+B 组合**：「五科综合」展示总段数与按综合表得的称号（鼓励每一科推进）；**总博士荣誉**另设，须五科各自博士 | 日常有正反馈，登顶不被稀释 | 多一张综合表 |

采用 C，数据：

```json
{
  "overall": {
    "ranks": [
      {"titleId": "tongsheng", "minTotalSegments": 1},
      {"titleId": "xiucai",    "minTotalSegments": 20},
      {"titleId": "juren",     "minTotalSegments": 60}
    ],
    "summitHonor": {"honorId": "honor.boshi.all", "requires": "all_subjects_title:boshi"}
  }
}
```

- 综合表的数值是**示例**，各称号 `minTotalSegments` 按各科已上线册数推算后由总监定稿；追加称号只追加行；
- 综合称号同样**读自账本**：综合段数 = 五科段数之和，只增不减，综合称号取表中满足条件的最高者；
- 总博士荣誉：须五科均得「博士」称号（对应真博士文凭，预留）；当前内容不可达，不显示。
- 这是学习路径上的展示设计，属于「中事」范畴的建议，最终由总监在审核（S-43-95）时选定；本文先按 C 写出数据格式，选项改变只改 `overall` 一块。

## 7. 收集：古籍页、秘籍、结业文书

### 7.1 `codex-pages.json`

```json
{
  "schema": 1, "subject": "math", "edition": "pep", "volume": "g3a",
  "book": {
    "bookId": "math.g3a.codex",
    "title": "观象册",                  // 秘籍名，原创
    "cover": "growth/art/codex_cover.svg"
  },
  "pages": [
    {
      "pageId": "math.g3a.codex.u01",
      "unitId": "u01",
      "title": "第一单元·观察物体",
      "summary": [                       // 本单元知识点摘要，必须取自教材知识点，不另写故事
        "站的位置不同，看到的形状可能不同",
        "看之前先说清是从哪个方向看",
        "从上面看正方体，看到的是正方形",
        "并排的方块从正面看，数能看见的个数"
      ],
      "kps": ["math.g3.v1.u01.k001", "math.g3.v1.u01.k002", "math.g3.v1.u01.k003",
              "math.g3.v1.u01.k004", "math.g3.v1.u01.k005", "math.g3.v1.u01.k006"]
    }
  ]
}
```

- `summary` 取自各课的「本课要点」（数学例：`learn/unit01.json` 每课 `keypoints` 屏的 `keyPoints`），**不另写故事**；数学页的摘要可由脚本从学习数据自动汇总、再人看一遍。评审口径：「教材里有没有」，没有就不写。
- 一单元一页；`kps` 引用该单元知识点，校验器检查存在。

### 7.2 发放

单元考场首次通过 → 发放该单元古籍页（物件账 `type: codexPage`）。**页内容读自数据表**，账本只记 `pageId`，所以修订摘要措辞时旧用户也能看到新措辞（只改措辞、不改 id）。

### 7.3 秘籍

结业大考通过 → 若本册所有古籍页已集齐则装订为秘籍（`type: codexBook`），进背包可翻阅回顾；若因某种原因缺页（例如后加了单元），仍然装订，缺页处显示「待补」，**不因缺页拒发**（只加不扣）。

### 7.4 结业文书（可保存、可分享）

- 数据 `certificate-template.json`（共通，各科不改）：学府印章 id、称号、形象图（来自形象部件）、册名、日期、一句固定贺词（模板，可换）。
- **硬条件**：文书上**不含真实姓名与任何个人信息**（0006）；只含形象与称号；日期取本机本地日期，不含出生日期、学校、班级。
- 分享：只导出一张图，不带任何用户标识；是否开放分享入口属未成年人功能，**法务复核前只在内测构建开放**（硬性规则 3）。

## 8. 束带与虚拟形象

### 8.1 束带表 `belt-table.json`（共通）

```json
{
  "schema": 1,
  "belts": [
    {"titleId": "tongsheng", "material": "cloth", "ramp": ["#F2EFE6", "#E8DCB8", "#C9D9C1", "#B7CBD9"], "art": "growth/art/belt_cloth.svg"},
    {"titleId": "xiucai",    "material": "brocade", "ramp": ["#4A6FA5", "#3D5A8C", "#7A5C9E"], "art": "growth/art/belt_brocade.svg"},
    {"titleId": "juren",     "material": "brocade_pattern", "ramp": ["#8C3B3B", "#A5502F", "#B5832F"], "art": "growth/art/belt_pattern.svg"},
    {"titleId": "jinshi",    "material": "jade", "ramp": ["#CFE3D4", "#A8C9B3"], "art": "growth/art/belt_jade.svg"},
    {"titleId": "hanlin",    "material": "jade_gold", "ramp": ["#A8C9B3", "#D4B04A"], "art": "growth/art/belt_jade_gold.svg"},
    {"titleId": "boshi",     "material": "taixue_belt", "ramp": ["#D4B04A"], "art": "growth/art/belt_taixue.svg"}
  ]
}
```

- 规则：**每升一段发一条束带**。第 n 段的束带 = `ramp[min(n, len(ramp)) − 1]`；`n` 超出 `ramp` 长度时沿用最后一色并追加 `+⌊(n − len)/len⌋` 道细纹（`stripe` 字段，由展示层叠加），**保证追加多少册都不用改表**。
- 颜色用十六进制只是占位；正式取色走 `ui-visual-v2` 的令牌，不使用强刺激色与高频闪烁（0043 视觉与休息）。
- 物件账 `type: belt`，`grantId = belt.<subject>.<titleId>.<n>`；**累积、只升不降、不收回**；形象可选择佩戴任一已得束带（默认佩戴最高）。
- 博士专属顶级束带只在表里占位（`reserved` 称号不显示）。
- 束带归属**科**：每科各发各的束带，首页「五科综合」佩戴时可选任一科的束带；综合称号不另发束带，避免再造一条账。

### 8.2 形象部件库 `avatar-parts.json`（共通；各科可追加科专属部件）

```json
{
  "schema": 1,
  "categories": ["face", "hair", "hairColor", "skin", "outfit", "accessory", "belt", "hand", "back"],
  "parts": [
    {
      "partId": "avatar.hair.01", "category": "hair", "name": "短发",
      "art": "growth/art/avatar_hair_01.svg",
      "anchor": "head", "z": 40,
      "unlock": {"type": "default"},
      "origin": "original", "license": "project-owned"
    },
    {
      "partId": "avatar.outfit.math.g3a", "category": "outfit", "name": "观象学子衫",
      "art": "growth/art/avatar_outfit_math_g3a.svg",
      "anchor": "torso", "z": 30,
      "unlock": {"type": "volumeFinal", "volumeId": "math.pep.g3a"},
      "origin": "original", "license": "project-owned"
    }
  ]
}
```

- `unlock.type` 取值：`default`（人人有）、`rank`（`{titleId, minSegments}`）、`volumeFinal`（`{volumeId}`，期末专属装扮）、`gear`（`{gearId}`）、`honor`（`{honorId}`）。**不得**出现「付费」「邀请」「连续天数」类型（0004、0081）。
- `origin` 必须是 `original`，`license` 必须是 `project-owned`（或在 `docs/third-party.md` 登记的允许商用来源，登记格式见 S-62-a 的产出）；校验器拒绝其他取值（不借用任何现有游戏、动漫的角色与服装造型）。
- 图由私有库按模板批量生成，**成图须人看**（§3.6.1.2、§4）；本文只定格式，不出图。
- 每个玩家的形象选择只存「各类别选了哪个 `partId`」，**不存任何可识别个人的内容**：不存照片、不存昵称之外的名字、不存脸部特征数据。

### 8.3 穿戴挂点与分层

形象画布：固定逻辑坐标 512×768（竖版），原点左上；各部件 SVG 按同一坐标绘制，**挂点只是名称，位置在 `anchors` 表里**，部件不自带绝对坐标。

```json
{
  "anchors": {
    "head":  {"x": 256, "y": 150, "w": 220, "h": 220},
    "torso": {"x": 256, "y": 400, "w": 260, "h": 280},
    "waist": {"x": 256, "y": 470, "w": 280, "h": 36},
    "hand":  {"x": 130, "y": 480, "w": 90,  "h": 90},
    "back":  {"x": 256, "y": 400, "w": 300, "h": 320},
    "companion": {"x": 420, "y": 640, "w": 120, "h": 120}
  }
}
```

| 挂点 | 放什么 | 说明 |
| --- | --- | --- |
| `head` | 脸型、发型、发色、配饰（头饰） | 以头部中心对齐 |
| `torso` | 服装 | 结业专属装扮放这里或 `accessory` |
| `waist` | 束带 | 叠在服装之上；`z` 高于 `torso` |
| `hand` | 手持装备（`gear.slot = hand`） | 由装备表的 `slot` 指定 |
| `back` | 背负（秘籍、书匣） | 秘籍入包后默认挂 `back` |
| `companion` | 乐乐 | **乐乐永远在场**，由 `Mascot` 组件绘制（`widgets/mascot.dart`），不被形象取代、不可卸下 |

- 分层由 `z` 决定（数字小在下），同类别只能选一个，`accessory` 可多选（上限 3，防画面杂乱）。
- 乐乐用现有 `Mascot(MascotPose, size)`；不新增 `MascotPose` 取值由实现行评估，本文不改。

### 8.4 数据与展示的稳健性

- 表里的 `partId`、`gearId` 若被**后续数据版本删除**，账本里的发放记录仍在：展示层找不到条目时显示通用占位并保留已选，**不抹掉用户已得的东西**（只加不扣）；校验器禁止新版本删除已发布的 id，作为第一道防线。
- 形象选择在读取时若部件不可用，回退到 `default` 部件，**不报错、不弹窗**。

## 9. 展示与实现拆分（建议，不属于本行）

本文只写设计。实现建议由总监评审后追加行，**不在本行范围**：

1. `packages/shared/lib/growth/spine/`：数据模型与校验器（`RankLadder`、`GearTable`、`AbilityTable`、`UnlockTable`、`ExamRules`、`CodexPages`、`BeltTable`、`AvatarParts`）、`InMemoryGrowthSpine`（实现 §4.2 的接口，账本走 `ProgressStorage`）；
2. 展示组件：`RankBadge`、`BeltView`、`AvatarView`（含挂点叠加）、`CodexBook`、`CertificateCard`，沿用「组件只接收数据，不调用接口」（gamification §7）；
3. `apps/hub/`：首页「五科综合」段位卡；成长一页（growth-page.md）加三块；
4. 各科：填本科九张表、接考场页、把游戏接入 `report/abilities`（各科评估行已含「接入成长主线」一项，§3.6）；
5. `badge-rules.md` 新增触发类型（`RankChanged`、`VolumeCompleted`）；中事，须总监决定；
6. 形象部件与束带的出图（私有库，成图人看）。

## 10. 样例：数学第一单元（「观察物体」，三年级上册）

数据来源（真实）：`apps/math/assets/pep/g3a/catalog.json`（第一单元 `title: 观察物体`、`entryText: 6 个知识点，30 题`、课：`观察简单的立体图形（k001、k002）`、`根据观测猜测积木形状（k003–k005）`、`长方体纸盒的展开（k006）`）；`docs/data/math-g3-unit01-knowledge-points.json`（`math.g3.v1.u01.k001–k006`，各 `level: 1`）；`apps/math/assets/pep/g3a/learn/unit01.json`（本课要点）。

以下全部为**样例**，名称、图、数值由数学对话在评估中定稿；本文只保证**格式自洽并能通过 §11 的校验**。

### 10.1 册表（`rank-ladder.json` 的 `volumes` 一行）

见 §6.2：`math.pep.g3a`，`titleId: tongsheng`，`finishSegments: 3`，预算 300，第一单元涨 40，结业补 45。第一单元考场通过后，本册修为 40/300（`XpBar(current: 40, total: 300, label: '本册修为')`）。

### 10.2 装备/招式（六个知识点，`gear-table.json` 摘要）

| 知识点 | 名称（样例） | `kind` | `slot` | 档位 |
| --- | --- | --- | --- | --- |
| `k001` 从上面看正方体的形状 | 俯观镜 | gear | hand | 1★ |
| `k002` 从正面数并排方块的个数 | 正面点数 | move | — | 1★ |
| `k003` 从上面看圆柱的形状 | 圆柱笔筒 | gear | hand | 1★ |
| `k004` 从上面看平放长方体的形状 | 平放方砚 | gear | hand | 1★ |
| `k005` 遮挡与从上面数个数 | 遮挡心算 | move | — | 1★ |
| `k006` 正方体的面的形状 | 方匣 | gear | back | 1★ |

（均为原创，不借用现成作品。数学第一单元现状只声明 1★；2★ 档位由数学以后补星级时**追加**，不改已有 id。）

### 10.3 能力与解锁（样例）

| 能力 | 需要 | 解锁 |
| --- | --- | --- |
| `math.view.top`（能从上面看） | `k001` 且 `k003` 且 `k004` 各 ≥1★（mode: all） | `stage` 类：观察物体「俯视」深一层关卡（`target` 待数学评估从 `stepFiles` 里指定） |
| `math.view.count`（会数方块） | `k002` 且 `k005`（all） | `mode` 类：并排方块的新模式（同上，待定） |

> 样例里的解锁目标写「待定」是因为**是否新增关卡属于学习路径变化，由数学评估提、总监定**；格式支持，不由本文替数学决定。

### 10.4 考场（`exam-rules.json`）

- 第一单元考场：6 个知识点 × `perKp 1` ＝ 6 题（≥ `minTotal 5`），过关线 0.67 → `ceil(6 × 0.67) = 5`；也就是 **6 题答对 5 题即过**（若觉得偏严，数学可把 `passRatio` 调成 0.5，属小事自行决定）。
- 通过后：功力 +40；古籍页「第一单元·观察物体」入账；重考不重复发放。
- 结果页提示「回去温习哪一式」：用 `wrongKps` 反查 §10.2 的名称（例如「回去温习：俯观镜」）。
- 考官：原创，`math.examiner.shishi`（视视，沿用 `catalog.json` 的 `guideOpening` 里已有的向导名「视视」，不新增人物与剧情）。

### 10.5 故事片引子（一句，模板）

模板：`{companion}今天来到{academyName}，要学{unitTitle}。`
样例：乐乐今天来到蒙馆，要学观察物体。——只一句，故事片内容仍紧贴教材知识点；换主题只改模板里的 `academyName`。

### 10.6 古籍页与册结业（见 §7.1）

第一单元古籍页摘要取自该单元各课「本课要点」；七个单元考场全过且结业大考通过后：升 3 段、秘籍「观象册」入包、结业文书、专属装扮「观象学子衫」（§8.2 样例）。

### 10.7 束带与形象样例

- 数学第一册结业得 3 段 → 3 条童生束带：素布带 `#F2EFE6`、麻黄带 `#E8DCB8`、青布带 `#C9D9C1`（`belt-table.json` 的 `tongsheng.ramp` 前三色）；
- 首批形象部件：`face`（2 款）、`hair`（3 款）、`hairColor`（4 色）、`skin`（4 色）、`outfit`（默认学子衫 1 件＋「观象学子衫」1 件）、`accessory`（1 件：书卷头饰），共 15 件，其中 14 件 `default`、1 件随数学第一册结业解锁。

## 11. 校验与测试方案（实现行落地用）

**数据校验器**（一个纯 Dart 函数，输入全部表，返回错误列表；用于 CI）：

| 校验 | 失败例 |
| --- | --- |
| 册预算相等 | `Σ unitGains + finishBonus ≠ finishSegments × powerPerSegment` |
| id 唯一与格式 | 重复 `gearId`；含大写或中文 |
| 引用有效 | `knowledgePointId` 不在内容包；`target` 不在目录；`titleId` 不存在 |
| 发布快照只追加 | 与上一版快照比对，已发布的 id 被删除或数值被改 |
| 个人信息 | 表里出现 `name/realName/photo/avatarUrl/phone/birthday/school` 等键（黑名单） |
| 形象来源 | `origin ≠ original` 或 `license` 非白名单 |
| 解锁类型 | `unlock.type` 出现付费、邀请、连续天数 |
| 考场只增不扣 | `retake ≠ unlimited`，或出现 `timeLimit`、`penalty`、`ranking`、`rank_compare` 之类字段 |

**账本与引擎测试**（对应 `InMemoryGrowthSpine`）：

1. 幂等：同一 `achievementId` 报两次，第二次 `duplicate=true`，无增量（对照 `GameResult` 的现有约束）；
2. 只升不降：先 2★ 后 1★ 迟到事件，装备档位保持 2★；
3. 重考通过同一单元不重复发古籍页与功力；
4. 结业大考通过一次性发 `finishSegments` 段；重考通过不再发；
5. 称号变化：物理八年级册首次结业，`firstTimeInTitle == true` 且 `toTitleId == xiucai`；
6. 追加数据不变更已得段位：账本里已有 3 段，往 `rank-ladder.json` 追加一册后，`rank()` 的结果不变；
7. 账本 JSON 往返：`ProgressStorage` 写入再读出，内容一致；`ProgressKey` 的 scope 不含 userId（已有校验）；
8. 无扣减入口：接口集合中不存在任何以 `remove/revoke/deduct/reset` 命名的方法（反射式契约测试，或用 `GrowthSpine` 的方法表断言）；
9. 综合表：五科段数之和对应称号；任何一科段数增加，综合称号不降；
10. 不含个人信息：`Achievement.detail` 序列化后不含黑名单键。

**最小原型**（实现行的第一步，约 150 行 Dart）：`InMemoryGrowthSpine`，只实现 `report` + `abilities` + `rank`，数据用 §10 的数学第一单元样例，跑通测试 1–6，再往外扩。

**不在本文测试范围**：视觉走查、束带配色、出图质量（走 `ui-visual-v2` 的验收与人看）。

## 12. 红线自检（对照 §3.6、0081、0006）

| 红线 | 本文做法 | 位置 |
| --- | --- | --- |
| 只加不扣 | 账本无删除；段位读账本；解锁、束带、荣誉不收回；数据只追加 | §0、§2.2、§4.4、§6.1、§8.1 |
| 不催不比 | 无倒计时、无排行榜、无连续天数、无断签；`retake` 只接受 `unlimited` | §5.2、§11 |
| 失败不掉级 | 失败不上报、不影响已得 | §5.3、§5.5 |
| 不含个人信息 | 形象仅预设部件；文书无姓名；`detail` 不放个人信息；校验黑名单 | §4.2、§7.4、§8.2、§11 |
| 不上传照片 | 形象无上传入口；数据格式无图像字段（仅 `art` 引用项目内资源） | §8.2 |
| 与 0022、0027 分工 | 经验等级留学科；徽章、积分、展示组件共通；功力是新的册内进度，不替代经验 | §2.3、§1 |
| 原创、不照搬 | 装备、招式、考官、部件全部原创；`origin: original` 校验 | §4.1、§8.2 |
| 世界观薄 | 只有考官与学府场景，一句引子；古籍页只放教材知识点摘要 | §7、§10.5 |
| 未成年人功能 | 文书分享、家长查看形象等入口法务复核前只在内测构建开放 | §7.4 |
| 学生数据不外发 | 账本存本机与学生令牌范围；不调用任何外部服务 | §2.2 |

## 13. 四维度自审

- **技术**：只新增一组数据表与两个调用点（`report`、`abilities`），复用 `MasteryChanged`、`ProgressStorage`、`pickForSession`、`Mascot`、`XpBar`；账本不反推，规避追加数据导致掉段；校验器与 10 条测试可落地。风险：`BadgeRule` 目前只认 `MasteryChanged`，升段徽章要等触发类型扩展（§9.5）。结论：可行。
- **趣味**：装备、招式、古籍页、束带、学府换场景、结业文书与专属装扮，给每一步可见的收获；趣味不靠剧情，靠玩法（§3.2 重做清单）+ 成长 + 收集。结论：满足。
- **故事**：外壳「书院赶考」薄，只有学府、考官和一句引子，不写主线剧情，不偏离教材。结论：满足。
- **吸引性**：一册只得几段、最高博士才登顶，有长期目标；不比较、不催促，失败可重修；综合与各科双层反馈。结论：满足。

## 14. 开放项与默认决定（无人值守，共通先定默认值）

1. **博士归属**：采用 §6.6 的 C（综合表＋总博士荣誉）。**默认，可由总监在审核时改**，只影响 `overall` 一块。
2. **每称号每册段数、`powerPerSegment`**：见 §6.2，默认 3/4/5 段、100/120/140；可调，已发布册不改。
3. **过关线**：单元 0.67、结业 0.7，各科可调（小事）。
4. **新增解锁/关卡是否改变学习路径**：本文不替各科决定；各科评估提，改变路径的由总监定（中事）。
5. **文书分享入口**：只在内测构建，法务复核前不开放。
6. **`badge-rules` 新触发类型**：待总监决定后另排行（中事）。

## 15. 变更记录

- v0.1（2026-12-21，S-62-c）：首版。对照 2026-12-21 main 的 `packages/shared` 真实接口写成；样例数据取数学三年级上册第一单元（真实目录与知识点编码）。
