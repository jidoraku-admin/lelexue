# 数学第二轮重做要求页（MA-58）

【开发｜数学｜#4438】2026-12-21。依据 `apps/math/docs/round2/assessment.md` §4 重做清单 R1–R10 与 `docs/planning/round2-play-and-explain-2026-12-21.md` §3–4。每个重做项一页，交私有库（jidoraku02/Lisa）写程序初稿；初稿只放 `apps/math/`，学生数据不进模型。

| 页 | 重做项 | 顺序 |
| --- | --- | --- |
| [r01-digit-place-regroup.md](r01-digit-place-regroup.md) | R1 数位竖式「十换一」（T5） | **试点，先做** |
| [r02-expression-bench.md](r02-expression-bench.md) | R2 算式拆解台（T2） | 并行 |
| [r03-ruler-and-balance.md](r03-ruler-and-balance.md) | R3 刻度尺与天平（T3、T4） | 并行，建议拆实现行 |
| [r04-line-and-angle.md](r04-line-and-angle.md) | R4 线与角工作台（T7） | 并行，建议拆实现行 |
| [r05-fraction-strip.md](r05-fraction-strip.md) | R5 分数条拼板（T8） | 并行 |
| [r06-net-folding.md](r06-net-folding.md) | R6 展开图折叠（T10） | 并行 |
| [r07-final-map.md](r07-final-map.md) | R7 期末闯关地图（T11＋复用） | 依赖 R1–R6 |
| [r08-choice-downgrade.md](r08-choice-downgrade.md) | R8 选择题页降级 | 随 R1–R7 |
| [r09-occlusion-variants.md](r09-occlusion-variants.md) | R9 补变化：找被挡住的方块（T1） | 并行 |
| [r10-unit-exam-hall.md](r10-unit-exam-hall.md) | R10 单元挑战泛化「考场」 | 依赖共通外壳 |
| [explain-videos.md](explain-videos.md) | 讲解短片方向 | 私有库出片 |

## 通用要求（各页共用，不再逐页重复）

### A. 样板
统一以「条块搭长度」为样板，照它的分层写：
- 判定与数据（纯 Dart）：`lib/build/length_judge.dart`——`LengthItem{id, knowledgePointId, prompt, targetMm, allowedUnits, hint}`、`judgeLength(item, parts) → LengthResult{correct, totalMm}`、`parseLengthItems(String) → List<LengthItem>`（不合法抛 `FormatException`；校验 `itemType == 'math.build'`、`variant`、`isValidKnowledgePointId`、目标可达）。
- 页面：`lib/build/length_page.dart`——`LengthPracticeLoader`、`LengthPracticePage({required items, MasteryTracker? tracker, void Function(List<MasteryDraft>)? onMasteryDrafts})`、`lengthConfigFor(item, {required AnswerReporter onAnswer, BuildResultReporter? onResult}) → DragBuildConfig`、`lengthFeedback(item, Placements) → String`。
- 测试：`test/length_judge_test.dart`（判定与数据）、`test/length_test.dart`（页面）。

### B. 共通接口（只调用，不改 `packages/shared`）
- `package:shared/game_kit/game_kit.dart`：`DragBuildConfig({onAnswer, onResult, id, slots, parts, layout, solution, judge, ordered, checkMode, critical, lockCorrect, allowHints, shuffleSeed})`、`BuildResult({attempt, perSlot, wrongCritical, completed})`、`Placements`。
- `package:shared/game_kit/engines.dart`：`DragBuildEngine`（`start(config)`、`placements`）。
- `package:shared/widgets/widgets.dart`：`LxButton.primary/secondary({label, onPressed, expand})`。
- 掌握度：`MasteryTracker.record(String knowledgePointId, bool correct)`、`takeNewDrafts() → List<MasteryDraft>`（`lib/mastery/mastery_tracker.dart`）。
- 需要共通尚未提供的能力时，**先在 #4255 提需求**，共通回复接口后再开工；初稿不得改 `packages/shared`。

### C. 题库（共通模型，决定 0022）
- 题为 `itemType: "math.build"`，用 `variant` 区分玩法；新增玩法＝新增 variant 加参数字段。数据放 `assets/pep/g3a/data/math-g3-unitNN-*-items.json`，根节点 `{"items": [...]}`，每题含 `id`、`knowledgePoint`、`prompt`、`itemType`、`variant`。判题在数学自己的 `*_judge.dart`。
- **新课只填数据（决定 0082）**：代码里不得写死任何一课的题面、数字、课号；评审口径是「新增一课只改 JSON 即可上线」。

### D. 视觉 v2
按钮用 `LxButton`；外框、反馈面板用共通组件；颜色只用 v2 令牌，页面不写色值（`test/math_v2_visual_test.dart` 会查）。

### E. 不累七条（0081，每页逐条满足）
1. 一组约 5 分钟，数据里 `groupSize`（默认 5 题）。
2. 不计时、无倒计时条。
3. 不催：无「快点」提示，不因停顿弹窗。
4. 不比：无排名、无与他人比较。
5. 答错不扣分、不掉星、不掉装备；反馈只说「再试试」，并给回到讲解的入口。
6. 不断签，不惩罚不来。
7. 每组结束给休息提示（样板 `lib/unit01/rest_reminder.dart`），可随时退出，进度保存。

### F. 必须带的单元测试（每页都要）
1. 判定：正确摆法判对；过多、过少、空盘、非法部件判错；顺序无关的玩法验证换顺序也对。
2. 数据：asset JSON 能被 `parseXxxItems` 解析；id 不重复；每题可解；非法数据抛 `FormatException`。
3. 页面：能进入；摆对后出现「下一题」；摆错只出「再试试」方向提示（不泄露答案数值）；一组做完出休息提示。
4. 不累：页面树里没有倒计时、排名组件（写法参照 `test/unit01_streak_summary_test.dart`）。
5. 只换数据：用另一课的 fixture JSON 喂页面，同一份代码跑通。

### G. 来源与许可
本批各页**只借玩法类型**，不引入具体开源项目代码，不照搬商业游戏的名字、角色、美术、关卡。若初稿想引入第三方代码或素材：须核对许可证为 MIT／Apache-2.0／BSD，保留署名，并登记 `docs/third-party.md`（该文件目前不存在，且不在数学负责目录，须先在 #4255 留痕）；GeoGebra 等非商用许可一律不用。

### H. 交付与回写
- PR 附 `apps/math` 下 `flutter analyze` 与 `flutter test` 完整输出与 head sha，并回写对应 WBS 行状态。
- 初稿质量与返工量：PR 描述写返工点，由总监汇总进 `docs/planning/round2-pilot-report.md`。
- 成长主线（产出、读取的能力）本批只在各页末节写字段与事件名，**不实现**，等共通 S-62-c 规则表格式定后另排。
- 讲不明白的知识点见 `explain-videos.md`，私有库出片，成片须人看。

### I. 各页固定小节
①玩法规则与动手怎么学会 ②文件结构与类名 ③状态管理 ④共通组件与题库接口签名 ⑤数据字段 ⑥样板 ⑦本页专属测试 ⑧成长主线。
