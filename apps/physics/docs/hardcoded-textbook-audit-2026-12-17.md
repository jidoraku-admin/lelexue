# PH-IN-20 物理写死课本内容核查报告（2026-12-17）

- 依据：决定 0082 第 9～12 条；S-54-a 契约口径（WBS 第 285 行：数据按「版本→册→单元→课」组织，路径 `assets/<版本>/<册>/…`，代码不得写死版本、册别、单元名与课本内容）。契约文件 `docs/architecture/shared/textbook-edition-contract.md` 核查时尚未合并，按 WBS 行描述的口径核查；契约合并后若路径约定有出入，以契约为准，下表「应抽成」只改路径前缀。
- 范围：`apps/physics` 的 `lib/`、`test/`、`assets/`、`mastery-rules/`。本行只核查，不改代码。
- 方法：grep「人教／八年级／上册／第N章／physics.g8.v1／chNN／assets/data|learn」，并通读 `entry.dart`、`core/lessons.dart`、`review/review_session.dart`、`learn/learn_data.dart`、`data/*`。
- 现状：物理只有一册（人教版八年级上册，6 章），资源平铺在 `assets/data/`、`assets/learn/`，没有「版本／册」目录层。

## 一、结论摘要
换版本或换册要改代码的根因有三：
1. 资源路径没有「版本／册」层；
2. 单元、课、关卡的目录是 Dart 常量，不是数据；
3. 章 N 的页面、故事、观测模拟是按章编写的 Dart 类（`ch01～ch06` 相关文件约 60 个），入口用 switch 与章号对应。

| 类别 | 项数 | 改动量 |
|---|---|---|
| A 版本／册／资源路径 | 4 | 中 |
| B 章名、课名、章数 | 5 | 中 |
| C 关卡与课、章的映射 | 5 | 大（`entry.dart` 最重） |
| D 知识点 ID 与名称 | 3 | 中 |
| E 页面与故事按章硬编码 | 5 | 大 |
| F 测试里写死的数据 | 3 | 大（机械） |
| G 数据文件自身 | 3 | 小 |

## 二、清单

### A 版本、册别、资源路径
| # | 位置 | 写死内容 | 应抽成 | 改动量 |
|---|---|---|---|---|
| A1 | `lib/entry.dart:73` 注释与 `buildSubjectEntry` 签名 | 「物理当前只覆盖初中（八年级上册）」；入口无版本、册参数 | 新增可选 `editionId`、`volumeId`（缺省人教版八上，不破坏签名），由 hub（S-52-c）传入；缺省值放 `assets/<版本>/edition.json` | 小 |
| A2 | `lib/data/level_repository.dart:9`、`data/ch0N_*.dart`、`review_session.dart`、`learn/learn_data.dart:108`、各观测页 `loadPhysicsString('assets/data/…')` 共约 30 处；`pubspec.yaml:68-74` | `assets/data/…`、`assets/learn/…` 平铺路径 | 统一经 `EditionPaths(edition, volume)` 取路径，文件移到 `assets/<版本>/<册>/{data,learn}/`；pubspec 同步 | 中 |
| A3 | `lib/core/chapter_progress.dart:132`（`scope: 'chapters'`）及进度键 `chNN-lM` | 进度作用域与键不含版本、册，换册会与旧册进度串 | scope 改为含版本与册，旧值读取时迁移；与共通 progress-store 对齐 | 中 |
| A4 | `lib/main.dart:27`、标题「乐乐学 · 物理 第一章」 | 独立运行入口固定第一章 | 标题与首页从目录取 | 小 |

### B 章名、课名、章数
| # | 位置 | 写死内容 | 应抽成 | 改动量 |
|---|---|---|---|---|
| B1 | `lib/core/lessons.dart:5-12` `physicsLessons` | 6 章全部课名 | `catalog.json`：`units[].title`、`units[].lessons[].title`；`lessonTitle()` 改读目录 | 小 |
| B2 | `lib/entry.dart:243-250` `_chapterNames` | 6 个章名 | 同 B1，同一份目录 | 小 |
| B3 | `lib/entry.dart:414-420` | 6 个「章 Boss」标题，第 6 章靠 `_` 兜底 | 目录 `units[].boss.title` | 小 |
| B4 | `lib/learn/learn_data.dart:105` `for ch = 1..physicsLessons.length` | 章数来自写死 Map，文件名拼成 `chNN.json` | 按目录遍历单元，文件名取目录里的 `learnAsset` | 小 |
| B5 | `lib/entry.dart:538-598` 各入口标题及 `ch0N_*_page.dart` 标题，含「第 N 章」的 lib 文件 85 个 | 标题里直接写「第三章 观测：…」 | 页面只写本关名称，「第 N 章」前缀由目录序号与单元名拼出 | 中（机械） |

### C 关卡与课、章的映射
| # | 位置 | 写死内容 | 应抽成 | 改动量 |
|---|---|---|---|---|
| C1 | `lib/core/lessons.dart:20-34` `dataLevelLesson` | 关卡 id→课号 | `catalog.json` 的 `lessons[].levels[]`（关卡 id、类型、入口名、数据文件） | 中 |
| C2 | `lib/core/lessons.dart:45`、`:55-60` `sliceLesson`、`lessonExtra` | 第一章 P1–P4 所在课、合并题库在其他课的额外入口 | 同 C1，允许同一关卡出现在多课 | 中 |
| C3 | `lib/entry.dart:487-610` 各章 `go(课号, 标题, 页面)` 手写列表，以及 `entry.dart:255-261` 的 `SliceLevel` switch | 每章每关的课号、标题、页面类 | 入口按目录生成关卡列表；页面类用「关卡类型→构造器」注册表（choice／observation／concept／workshop／boss／review） | 大 |
| C4 | `lib/entry.dart:283` `int.parse(entry.id.substring(2, 4))`、`levels.json` | 从关卡 id 字符串截章号，id 必须是 `chNN-…` | 目录显式写 `unit` 字段；`levels.json` 并入目录 | 小 |
| C5 | `lib/core/chapter_progress.dart:72-73` | 「第 N 章 Boss 通过才开第 N+1 章」写在代码里 | 目录 `units[].unlockAfter`，缺省按顺序 | 小 |

### D 知识点 ID 与名称
| # | 位置 | 写死内容 | 应抽成 | 改动量 |
|---|---|---|---|---|
| D1 | `lib/review/review_session.dart:14-92` 六个 `chNNKnowledgePointNames` | 33 条 `physics.g8.v1.uNN.kNNN`→中文名 | `knowledge-points.json`（id、名称、所属单元），复习选取读它 | 中 |
| D2 | `lib/data/ch01_questions.dart:116-119`、`ch02～ch06_boss_questions.dart` 各约 5 行 | 知识点 ID→Boss 考点枚举 | 题目数据带 `bossPoint` 字段，枚举删除 | 中 |
| D3 | `lib/main.dart:42` | 单个知识点 ID 常量 | 从第一关数据读 | 小 |

ID 中的 `g8.v1` 本身带册与版本标记：换版本时由数据自带不同前缀，代码不得解析它。

### E 页面与故事按章硬编码
| # | 位置 | 写死内容 | 应抽成 | 改动量 |
|---|---|---|---|---|
| E1 | `lib/ch0N_*_page.dart`、`ch0N_*_logic.dart`、`ch0N_*_observation*.dart` 约 60 个文件 | 每章观测、工坊、Boss 是专写的 Dart 类，部分情境文字、选项、参数在 Dart 里 | 文字与参数移入 `data/*.json`（部分已在 `ch0N-*.json`）；模拟器本身（光路、温度曲线等）是物理机制，可保留，按「模拟类型＋参数」引用 | 大 |
| E2 | `lib/story/{echo,frost,gem,garden,mirror_maze,race}_story.dart`；`entry.dart:321-329` | 故事脚本在 Dart 里；关卡 id→故事的 switch | 脚本放 `story/<id>.json`，目录 `levels[].story` 指向；镜头渲染保留 | 大 |
| E3 | `lib/concept/k1～k6_*_shots.dart` | 概念镜头文案与时间轴在 Dart | 同 E2 | 中 |
| E4 | `lib/p2_speed_questions.dart`、`p3_uniform_questions.dart`、`p4_frame_questions.dart`、`ch03_temperature_questions.dart`、`ch03_sublimation_questions.dart`、`ch05_lens_concept_questions.dart` 等及文件头「教材依据：人教版八年级上册第N章第N节 p.NN」注释 | 题目文案在 Dart 里 | 题目移入数据 JSON（共通题目模型）；教材依据放数据文件 `source` 字段 | 中 |
| E5 | `lib/learn/knowledge_album_page.dart` | 知识卡册按写死章课表展开 | 改读目录 | 小 |

### F 测试里写死的数据
| # | 位置 | 写死内容 | 应抽成 | 改动量 |
|---|---|---|---|---|
| F1 | `test/` 含 `chNN` 的 87 个文件、含「第 N 章」的 44 个；`entry_by_lesson_test.dart`、`choice_level_by_lesson_test.dart`、`learn_ch02_06_data_test.dart` 直接引用 `physicsLessons`、`dataLevelLesson` | 断言写死章名、课数、关卡数 | 结构断言（每课有关卡、每关有数据文件、ID 唯一）改为遍历目录；内容断言只留在对应数据测试里 | 大（机械） |
| F2 | `test/review_loader_book_test.dart`、`ch01_review_test.dart`、`ch01_review_3star_test.dart`、`ch01_p1_data_test.dart`、`ch01_p2_p4_boss_data_test.dart`、`ch02_review_test.dart` | 直接写 `physics.g8.v1.u01.k001` 等字面量 | 从知识点表取 | 小 |
| F3 | `test/` 内 `assets/data/…` 路径 | 平铺路径 | 经 `EditionPaths`（随 A2） | 小 |

### G 数据文件自身
| # | 位置 | 内容 | 处理 | 改动量 |
|---|---|---|---|---|
| G1 | `assets/learn/ch0N.json` 的 `source`、`chapter`、`lessonId: ch01-l1` | 来源含「人教版八年级上册第一章」；课 id 由章课号拼成 | 属于数据，保留；目录里登记 | 小 |
| G2 | `mastery-rules/physics.json` | 只有通用规则，无课本内容 | **无需改**，换版本直接复用 | 无 |
| G3 | `assets/data/levels.json` | `entryLabel` 带「第 N 章」 | 并入目录，入口名只写关卡名 | 小 |

## 三、与版本无关、保留不动
- 音频与音效、灯灯引导、掌握结算（`lib/mastery`）、进度存取、`physicsUnlockAll`。
- 物理机制模拟（尺读数、速度计算、光路、温度曲线、密度计算）：是机制不是课本内容，可跨版本复用；新版本某章没有对应机制时再另写。

## 四、建议修复顺序（供总监另排，本行不做）
1. **目录数据化**（B1～B4、C1～C5、G3）：新增 `catalog.json`，`entry.dart` 与 `lessons.dart` 读目录，页面用类型注册表。1 个 PR。
2. **资源路径带版本与册**（A1～A4、F3）：移动文件、路径收口、进度 scope 迁移。依赖 S-54-a 与 S-52-c。
3. **知识点表与 Boss 考点数据化**（D1～D3、F2）。
4. **页面与故事内容出 Dart**（E1～E5）：按章分批（6 章各 1 PR），改动最大，可在真要开发新版本那一章时再做。
5. **测试改为遍历目录**（F1）：随 1～4 逐批更新。

验证口径：「换版本只换数据」＝复制一份 `assets/<版本>/<册>/` 改目录与内容，不改任何 `.dart`，`flutter test` 全绿且入口列出新册的单元与课。

## 五、检查口径是否可执行
- 门禁命令（修复后应命中 0，数据文件与注释除外）：`grep -rnE "第[一二三四五六七八九十]+章|physics\.g8\.|人教版|assets/(data|learn)/" apps/physics/lib`。
- 本次核查命中：含「第 N 章」的 lib 文件 85 个、test 文件 44 个；含 `physics.g8.v1` 的 lib 文件 8 个、test 文件 6 个；含 `chNN` 的 test 文件 87 个。
