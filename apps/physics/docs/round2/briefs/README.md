# 物理第二轮重做要求页（PH-IN-36）

【开发｜物理｜#4256】日期：2026-12-21。依据：`../assessment.md`（PH-IN-35）、`docs/planning/round2-play-and-explain-2026-12-21.md` §4、决定 0081（不累七条）、0082（只改数据）、0083（私有库出稿）。

本目录每个文件是**一页要求**，可直接交私有库写程序初稿。只改本科目录；不含学生数据；不引用具体商业游戏（「改造自」只写玩法类型）。

## 一、页面索引与优先级

| 页 | 内容 | 模板 | 优先级 |
| --- | --- | --- | --- |
| [r0-learn-sim-wiring.md](r0-learn-sim-wiring.md) | 学习屏 sim 接线与只读学习版（修空白页） | 全部只读形态 | **试点 1** |
| [r1-templates.md](r1-templates.md) | 六个模板的公共接口与目录约定 | T1–T6 | 先于 R2–R12 |
| [r2-gauge-reading.md](r2-gauge-reading.md) | 量具读数台 | T3 | **试点 2** |
| [r3-speed-track.md](r3-speed-track.md) | 赛道测速场（P2、P3） | T1 | 并行 |
| [r4-frame-window.md](r4-frame-window.md) | 窗外列车（P4 参照物） | T1 | 并行 |
| [r5-pitch-console.md](r5-pitch-console.md) | 调音台（音调观测） | T1 | 并行 |
| [r6-heat-control.md](r6-heat-control.md) | 火候控制（熔化凝固、沸腾） | T4 | 并行 |
| [r7-state-conveyor.md](r7-state-conveyor.md) | 三态传送带（升华凝华） | T4 变体 | 并行 |
| [r8-mirror-light-path.md](r8-mirror-light-path.md) | 平面镜成像并入光路模板 | T2 | 并行 |
| [r9-camera-studio.md](r9-camera-studio.md) | 摄影棚（凸透镜成像） | T2 | 并行 |
| [r10-checks-in-game.md](r10-checks-in-game.md) | 13 个选择关改为游戏内过关考验 | 无 | 依赖 R2–R9、R12 |
| [r11-exam-hall.md](r11-exam-hall.md) | 章 Boss、章复习改为书院考场 | 无 | 并行 |
| [r12-weigh-appraise.md](r12-weigh-appraise.md) | 称量与鉴宝 | T6 | 并行 |
| [explain-videos.md](explain-videos.md) | 讲解短片方向（4 条）与操作演示对照 | 无 | 交私有库出片 |

试点顺序：先 **R0**（不依赖美术、能立刻消除空白页），再 **R2**（T3，改动面小）。试点初稿的质量与返工量记入 `docs/planning/round2-pilot-report.md`（由总监在试点后建立，本科只提供数据）。R3–R12 在试点判定「返工少」后批量交付；判定前本科也可自己写，不阻塞。

## 二、每页统一字段（私有库按此验收）

①玩法规则与动手怎么学会；②文件结构与类名；③状态管理方式；④要调用的共通组件与题库接口签名；⑤样板（一个现有游戏）；⑥必须带的单元测试；⑦不累七条逐条对照；⑧来源与许可证。

## 三、全科通用约定（各页不再重复）

**目录与命名**（现有代码为平铺 `apps/physics/lib/`，新代码按下列放，不搬旧文件）：
- 新模板代码：`apps/physics/lib/templates/<模板名>/`；数据文件：`apps/physics/assets/pep/g8a/data/<页id>.json`；测试：`apps/physics/test/templates/`。
- 资源读取只用 `core/physics_assets.dart` 的 `loadPhysicsString(physicsData('<文件名>.json'))`，不直接用 `rootBundle`（hub 以包路径引用时才不出错）。
- 页面构造都带 `String? source`（测试注入 JSON），与 `Ch01LabPuzzlePage({onSolved, source})` 一致。
- 文案不写进 Dart，放数据文件的 `texts`，键表常量 `xxxTextKeys`，并有「键齐全、缺键抛 `FormatException`」测试（样板：`parsePuzzleData`、`puzzleTextKeys`）。
- 纯逻辑（判定、物理量计算）写成无界面依赖的顶层函数，放单独 `.dart`；样板：`ch01_lab_puzzle.dart` 的 `puzzleTime/puzzleSpeed/puzzleHit`。

**共通组件**（`package:shared/widgets/widgets.dart`）：按钮用 `LxButton.primary/secondary(label:, onPressed:, expand:)`，空状态用 `LxEmptyState`，拖拽搭建用 `DragBuildEngine`（`shared/game_kit/engines.dart`）＋`DragBuildView`。颜色、间距用视觉 v2 令牌，不写死色值。题目走共通题目模型与校验（0022），不另造题型。

**不累七条**（0081 第 8 条，每页末尾逐条写做法）：①一组约 5 分钟，随时可停、不丢进度；②一屏一件事；③不用倒计时、扣血、公开排行；④同一题型不连续超过 3 题；⑤连续答错自动降档并提示；⑥完成先肯定收获，断签不惩罚、不清零；⑦遵守 0043。失败可撤回再试，不扣已得。

**测试要求**：每页至少三类——数据解析（键齐全、缺键报错）、纯逻辑（边界值）、页面流程（`testWidgets`：打开→操作→结果文案→可再试）。本地跑 `flutter analyze` 与 `flutter test`，PR 贴完整输出；连续失败 3 次停手，给 #4256 打 `needs-decision`。

**成长主线**：各页的「产出/读取」按 `../assessment.md` 第五节；掌握步骤沿用被替换页在 `lib/entry.dart` 的写入方式，`lib/growth_export.dart` 的 `PhysicsGrowthExport` 只读导出，不新建存档字段；规则表（成果换道具、能力解锁玩法）是共通数据，物理只填自己的表。

**样板仓**：`lib/ch01_lab_puzzle.dart`＋`test/ch01_lab_puzzle_test.dart`＋`assets/pep/g8a/data/ch01_lab_puzzle.json`——结构、注入方式、文案键、测试写法以它为准。

**第三方包与许可证**：本轮默认**不新增依赖**，全部用 `CustomPainter`＋Flutter 内置动画。若某页确需引入包，须先核实为 MIT/Apache-2.0/BSD，建立 `docs/third-party.md`（目前不存在，由首个引入者建：包名、版本、许可证、用处、使用页）并在 PR 写明；候选 `flame_forge2d` 本轮无页需要，不引入。禁止复制具体商业游戏的名字、角色、美术、关卡、音乐。

**私有库交付约定**：初稿只放本科目录；学生数据不进模型；密钥不进仓库。初稿 PR 附：analyze/test 全文、head sha、与本页验收条目的对照表；审核泳道按「接口签名与现有代码一致」核对。

## 四、签名核对（现有接口，写于 2026-12-21 main）

| 接口 | 位置 | 签名 |
| --- | --- | --- |
| 学习屏 | `lib/learn/learn_page.dart:12` | `LearnLessonPage({title, lesson, initialScreen, texts, Widget Function(String simId)? simBuilder, onLearned})` |
| 入口接线 | `lib/entry.dart:474` | `simBuilder: (id) => id == 'ch01_observation' ? const _Ch01ObservationLoader() : const SizedBox.shrink()` |
| 内置只读模拟 | `lib/learn/learn_sim.dart` | `LearnSimView({simId, AnimationService? service})`；`kLearnSimAssets`：simId→数据文件（只登记 `ch01_observation_slope`） |
| 观测页（可嵌入） | `lib/ch01_observation_page.dart:13` | `Ch01ObservationPage({scenario, ui, animationService, embedded = false})` |
| 音调观测 | `lib/ch02_pitch_observation_page.dart:20` | `Ch02PitchObservationPage({source, loader})` |
| 参照物页 | `lib/p4_frame_page.dart:60` | `P4FramePage({required questions, source})` |
| 刻度尺判定 | `lib/core/readings.dart:16` | `bool isCorrectRulerLength(double answerCm, double trueCm)`；`rulerDivisionCm = 0.1`、`rulerToleranceCm = 0.02` |
| 速度判题 | `lib/core/speed_answer.dart:68` | `SpeedJudgement judgeSpeedAnswer(String input, double trueMetersPerSecond)` |
| 资源读取 | `lib/core/physics_assets.dart` | `Future<String> loadPhysicsString(String key)`；`physicsData(String file)` |
| 解谜样板 | `lib/ch01_lab_puzzle.dart:106` | `Ch01LabPuzzlePage({onSolved, source})`；`PuzzleTier`、`puzzleTime/puzzleSpeed/puzzleHit/tierAfterMisses`、`parsePuzzleData`、`puzzleTextKeys` |
| 拖拽搭建 | `packages/shared/lib/widgets/drag_build_view.dart:9` | `DragBuildView({engine, submitLabel, undoLabel, clearLabel, onSubmitted})` |
| 按钮 | `packages/shared/lib/widgets/lx_ui.dart:256` | `LxButton.primary/secondary({Key? key, label, onPressed, expand = true})` |

私有库写初稿前须再核对上述位置；行号变了以代码为准，签名不一致时在初稿 PR 说明，不改现有接口。
