# C-R8 粒子/配平台

【开发｜化学｜#3437】范围：u03.l2 原子结构、u04.l2 水的组成、u04.l3 化学式、u05.l2 配平、u06.l1 碳单质。模板：「粒子/配平台」新增（数据驱动）。建议拆成 5 个实现行并行。通用要求见 [README.md](README.md)。玩法类型：粒子／积木搭建。

## ①玩法规则与动手怎么学会
- 画面：粒子库与一张搭建台，按课分配任务：
  - u03.l2：拖粒子搭出指定原子，排核外电子。
  - u04.l3：拖原子搭化学式（积木式拼分子）。
  - u05.l2：拖原子到方程式两侧，直到两边原子数相等（配平）。
  - u04.l2：点「通电」看水分解，数两种气体体积比。
  - u06.l1：对比金刚石与石墨的原子排列，拖原子摆出两种排列。
- 动手学会：微观世界靠亲手搭，守恒与比例自己数出来。

## ②文件结构与类名
- `lib/content/particle_bench_model.dart`：`ParticleKind{id, label, charge?}`、`ParticleRule{type, args}`（如 `count_equals`、`balanced`、`ratio`）、`ParticleTask{id, knowledgePointId, title, particles, rules, targetState, groupSize, safety, explain}`；`judgeParticle(ParticleTask, BenchState) → ParticleResult{ok, failedRules}`；`parseParticleTasks(String)`（不合法抛 `FormatException`）。
- `lib/slices/particle/particle_bench_page.dart`：`ParticleBenchPage({required ChemistryScoring scoring, required ParticleTask task})`、`ParticleStage`。拖拽用 `DragBuildEngine`（槽位=台面格），数量类任务用计数器，不足先向 #4255 提需求。
- `assets/rj/g9a/data/chemistry_particle_tasks.json`。
- 测试：`test/particle_bench_model_test.dart`、`test/particle_bench_page_test.dart`。

## ③状态管理
`StatefulWidget`；`BenchState`（各粒子计数与摆放）放页面 State；规则判定为纯函数；首次提交计一次 `recordAnswer`。

## ④接口
共通同 README §B；题库：概念题（课后题 3★ 的知识点 id），3★ 须新语境（`recordAnswer(newContext: true)`）。

## ⑤数据字段（新课只填）
`particles[]`、`rules[]`、`targetState`、`groupSize`；配平类 `rules` 用 `balanced{equation}`，**方程式只来自数据，不写死**。

## ⑥样板
`lib/slices/f01_build/build_page.dart`。

## ⑦专属测试
- 配平：两边原子数相等判对，少一个氢判错并提示「哪种原子不够」；系数换顺序仍对。
- 原子搭建：质子数决定元素，错一个判错；电子层容量规则。
- 数据：`rules` 类型都已实现；非法抛 `FormatException`；任务可解。
- 页面：做对出下一步，做错出「再试试」并可回「学」；不泄露答案。
- 只换数据：换一个方程式 fixture 同一页面跑通。

## ⑧成长主线（不实现）
产出：「粒子搭建师」；读取：学完对应「学」后解锁。事件名 `chemistry.particle.task_done`。
