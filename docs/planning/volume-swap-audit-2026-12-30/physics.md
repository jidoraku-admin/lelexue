<!-- 附录：physics 分报告，生成于 2026-12-30，基于 main e44163d85；试验代码在云端临时工作树，未提交 -->
# 物理：换册能否只换数据（核查与实测，2026-12-30）

依据：origin/main e44163d85，apps/physics；试验在 worktree /tmp/wt-physics，未提交未推送。

## 一、结论
**物理属于「补几处就能换」里偏重的一类，不是「直接换」。**
- 骨架已数据化：目录（catalog.json）、版本册路径（`physicsData()` 取 `catalog.root`）、进度键分册、知识点表、概念关题库、学习讲解、复习题库、归类 Boss 的数据都在 `assets/pep/g8a/` 下。lib 里找不到 `g8a`/`pep` 字面量。
- 但**玩法页面、Boss 页、复习章表、学习仿真、步骤里的 page 名**仍按八年级上册的六章写在 Dart 里。下一册只要有新实验或新玩法，就必须写代码。
- 若下一册只用「概念选择关 + 学习讲解 + 复习 + 归类 Boss + 知识卡」这几类通用玩法，补下面 A 类 3 处后即可只换数据（实测见第三节）。
- 契约脚本报「defaultEdition 未指向 published」是**数据不合契约**，不是脚本错。见 A1。

## 二、写死清单（文件:行 · 内容 · 应抽成 · 改动量）
### A 类：换册会直接断（先修）
| # | 位置 | 问题 | 应抽成 | 量 |
|---|---|---|---|---|
| A1 | `assets/editions.json` | ①缺 `grades` 层（契约 1.3：版本→年级→册）；②`catalog` 带 `assets/` 前缀（契约要求相对 assets/）；③缺 `stage`。脚本因此看不到任何 published 册，报「未指向 published」。**hub 的 `edition_nav.dart:128-152` 解析不到 grades，整科返回 null，物理永远出不了选册。** | 改成契约格式；`core/editions.dart` 的解析和 `catalogAsset` 一并改（现在直接拿 catalog 字符串当资源路径，没有拼 `assets/`）；`test/editions_test.dart:9-12` 同改 | 小 |
| A2 | `lib/review/review_loader.dart:28-45` `reviewChapters` | 固定 6 个题库文件 `ch01..ch06ReviewAsset`（`review_session.dart:11-53`）。**册章数不是 6 就崩**：实测 1 章册点「复习」抛 `RangeError (length)`；章数超 6 的册后面章没有复习 | 复习文件名改由 catalog 的 `review.asset` 给出，章数由 catalog 决定 | 小 |
| A3 | `lib/entry.dart:1518-1580` `_bossPage` | Boss 页码只认 `ch01_boss..ch06_boss`，各自带固定文件名 `bossbasket-chNN.json` 与 `chapter: N`；未知码走「Boss 暂未开放」兜底 | catalog 的 `boss` 写 `type:basket, asset:…`，Dart 只留一个通用归类 Boss；回顾故事（`_gemBossStory`、`boss-recap-ch02/03`）也进数据 | 中 |
| A4 | `lib/growth/growth.dart:207` | 知识点 id 前缀写死 `physics.g8.v1.u..`，下一册（八下 v2）会和八上撞 id，掌握记录串册 | 前缀从 catalog/knowledge-points 取（共通 S-54-a 须先定 id 规则，物理不自改） | 中，需共通 |
| A5 | `lib/learn/learn_sim_registry.dart`（503 行，约 95 处 chNN）、`lib/learn/learn_page.dart:416,448`、`learn_sim_*.dart` | 学习页内嵌仿真按「课 id → 具体 Dart 仿真」写死，换册后这些课没有仿真（不崩，只是没有） | 仿真按类型注册、课里写类型和参数；通用仿真之外新实验要写代码 | 大 |

### B 类：新增玩法才需要（页面本身是八上专用）
- `lib/entry.dart:1471-1504` `_pageRegistry`：约 35 个 page 码，对应 `ch01_lab_puzzle`、`ch02_pitch_observation`、`ch03_boiling_observation`、`ch04_*_series`、`ch05_lens_*`、`ch06_density_*` 等。每个页面自己带章号命名的 Dart 与数据文件名（`lib/ch0N_*.dart` 共约 50 个文件，数据名由 `physicsData('ch0N-….json')` 写死在 Dart 里，如 `entry.dart:1052,1121`、`story_data.dart:86-132`、`data/ch01_questions.dart:22-26`）。
- 第一章专用：`SliceLevel`（p1–p4 闯关，`entry.dart:688` 用 `SliceLevel.values.byName`）、`p2_*`、`p3_*`、`p4_*`、`ch01_boss_*`。
- `lib/core/lessons.dart` 等已读 catalog，没问题；`story_data.dart` 的 6 个故事 getter 固定文件名（可复用文件名但不能增减故事）。
- 工具与模板：`lib/templates/t1_param…t6_weigh`、`concept_ops/*bench*`（色散、透镜、密度、温度台）都是八上物理量专用。
- **复用判断（八下：力、运动和力、压强、浮力、功和机械能、简单机械；九年级全一册：内能、热机、电路等）**：①可复用：概念选择关、数据关卡、学习屏模板（compare 等）、复习、归类 Boss、知识卡册、故事片卡、掌握结算、成长；②不可复用：所有 `ch0N_*` 观测与仿真页（光路、熔化、凸透镜等）、刻度尺读数台、参照物拖拽；压强、浮力、杠杆、电路都要新写交互页，每章约 2～4 个页面。
- 判断：**新册每章的概念关、复习、Boss 可纯数据；每章的「实验台/观测页」仍是代码活**，建议新册第一版只做通用玩法，实验页分批补。

### C 类：未版本化的资源
- `assets/voice/ch2`、`assets/voice/ch3`、`assets/art/story/ch2`、`ch3`（pubspec 76-90 行）不在 `<版本>/<册>/` 下，是八上第二、三章配音与故事图，换册会和新册同名冲突。应迁入 `assets/pep/g8a/`（改路径引用）。小～中。
- `assets/art/subject.svg`（学科主图）、`assets/audio/`（通用音效）按契约属 common，可留。
- `catalog.json`、`levels.json` 里的 `root`、`levelsIndex`、关卡 `asset` 都是带 `assets/pep/g8a/` 的绝对资源路径（数据里写死版本册）；换册要整份改前缀，建议改成相对 root。小。
- pubspec 每册要手工加 6 行目录（`pubspec.yaml:76-82`）。契约认可，但新册忘登记会 404；建议脚本检查。
- 单元码 `ch01..ch06` 不合契约的 `u01` 形式（契约 1.1），知识点表里 unit 用 ch01 而 id 用 u01，两套并存；进度键、课键（`ch01-l3`）都用 ch。要改须同时迁移进度（PH-IN-25 已有迁移机制）。中，需共通。

### D 类：考试、掌握、成长
- `assets/pep/g8a/exam/` 只有第一章一份考题（`physics-g8a-ch01-exam-items.json`），`growth/exam-rules.json`、`rank-ladder.json`、`unlock-table.json` 等 8 份是**数据文件，物理 lib 没有读取它们的代码**（lib 里查不到 `exam-rules`、`exam-items`、`unlock-table`；只有 `shared/growth/spine/spine_data.dart` 的数据模型，且仅 `in_memory_growth_spine` 用）。即考试与成长体系**物理侧尚未接入 App**，换册时无写死问题，但也不可能被「导入替换」验证。`test/growth_data_test.dart:7,23` 写死 `assets/pep/g8a/...`。
- `mastery-rules/physics.json` 与册无关，可通用。

## 三、实测（假「八年级下册」，1 章 2 课，全自编）
造的数据（均在 /tmp/wt-physics/apps/physics/assets/pep/g8b/，试验后不保留）：`data/catalog.json`（单元码 u01、2 课、steps 只放 `levels`，boss 指 `ch01_boss`）、`levels.json` + 1 个概念选择关（2 题）、`knowledge-points.json`（2 点）、`ch01-review.json`（4 题，沿用八上复习题格式）、`bossbasket-ch01.json`（原样复制）、`learn/u01.json`（2 课，沿用八上讲解屏）、从 g8a 复制的 `*-ui.json`（hub/entry/common/lamp/review 文案共 5 份 + `learn/ui.json`）；editions.json 追加 g8b；pubspec 加 6 行目录。测试：`test/exp/fake_volume_test.dart`、`fake_volume2_test.dart`。
| 环节 | 结果 |
|---|---|
| 选到册 | **通过**。`buildSubjectEntry(edition:'pep', volume:'g8b')` → catalog 解析为 g8b、单元数 1，页面显示「第一章 力（假）」。**hub 的选册列表看不到它**（A1：editions 缺 grades，`edition_nav` 返回 null），所以现在 hub 里没人能选到第二册，只有学科入口直传参数才行 |
| 学 | **通过**。点「学：本课学习」进入学习屏（读 `learn/u01.json`，因 `unitKey`=u01 取文件名 u01.json） |
| 练 | **通过**。数据关卡「概念关：力（假）」入口出现，进入第 1/2 题可作答（需 `unlockAll` 或先学；先学后练门槛生效） |
| 复习 | **断**。点「复习」抛 `RangeError (length): Invalid value: Only valid value is 0: 1`（`review_loader.dart:28` `reviewChapters` 固定取 6 个文件，A2） |
| 闯（Boss） | **通过但靠复用**：必须把 Boss 页码写成 `ch01_boss` 并放文件 `bossbasket-ch01.json`，内容是八上第一章的 4 轮归类，只能整份换数据；改成别的码会落到「Boss 暂未开放」（A3） |
| 考完 | **无法测**：物理没有考试入口代码（D 类），只能确认考题数据文件放得下 |
| 其他 | UI 文案文件（5 份 + learn/ui.json）要随册复制一份，否则读不到；资源不存在时多为静默回退，不报错，容易漏（如 art 缩略图回退主图） |
本轮没有出现连续失败；每次测试一次过或有明确断点，未触发熔断。

## 四、要补的改动清单（交总监排，我没动共用部分）
1. 物理：A1（editions 契约格式 + 解析 + 测试）、A2（复习数据化）、A3（Boss 数据化）、C 类路径整理（配音与故事图迁入册目录；catalog/levels 改相对路径）。
2. 共通（先决）：知识点 id 规则（A4，八下 v2 与八上 v1 不撞）、单元码 ch→u 是否迁移、hub 选册对物理的验证、考试与成长体系如何接入各科（目前物理未接）。
3. 学习仿真与观测页：按类型注册改造（A5、B 类）。大，且与新册内容同步做。
4. 契约检查脚本补：catalog 路径解析若带 `assets/` 前缀要报「路径格式」而不是笼统的 published 错。

## 五、一册完整内容的数据清单与建议分工（物理）
| 数据 | 内容（八上六章为例） | 谁做 |
|---|---|---|
| 目录 catalog + 知识点表 | 章、节、知识点、考点 | 循环生成，人工核对对照教材目录页码 |
| 概念关、应用关题库 | 每章 2～4 个选择关（每关约 5～8 题） | 循环生成，审核泳道核对 |
| 学习讲解屏（learn/chNN.json） | 每节约 4～6 屏，含图示模板数据 | 循环生成；示意图用模板数据，复杂图 svg 私有库出 |
| 复习题库 | 每章约 20 题（八上每章 1 份） | 循环生成 |
| Boss 归类数据 | 每章 4 轮 | 循环生成 |
| 考试题库与规则 | 每章单元考题、册末考 | 循环生成，人工抽核（物理侧还没读它，需先接入） |
| 故事（剧本+分镜） | 每章 1 个，按 0095 自查定稿 | 私有库出文稿与分镜，Claude 核对 |
| 讲解片 | 每章 1 部 | 私有库出片，做片线程核对 |
| 配音、音效 | 故事与讲解配音 | 私有库 |
| 插画（章缩略图、概念图） | 每章 1 张缩略图 + 若干 svg | 私有库 |
| 观测与仿真页代码 | 每章约 2～4 个新页面 | 开发泳道写代码（不是数据） |
| UI 文案 5 份 + learn/ui.json | 复制后改册名 | 开发泳道 |
| pubspec 登记、editions 登记 | 每册 6 行 | 开发泳道 |

## 六、样板册建议
物理建议先做**八年级下册第一章「力」**（教材第七章）：概念多、仿真需求少（弹簧测力计读数可复用刻度读数模板 t3_gauge），通用玩法覆盖最全；先做 A1～A3 后，用 1 章数据验证「选册→学→练→复习→Boss」全流程，再扩其他章。九年级全一册电学、热学的实验页多，放后面。
