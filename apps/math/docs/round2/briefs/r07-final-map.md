# R7 期末闯关地图（复习）

【开发｜数学｜#4438】范围：第 7 单元 1–5 课。其中 7-5 搭配与比赛场次新增 T11 搭配树，其余复用 T1–T10。通用要求见 [README.md](README.md)。**依赖 R1–R6 的玩法先落地，才能抽小关；先做搭配树，再做地图。**

## ①玩法规则与动手怎么学会
- 地图：按薄弱点（读 `MasteryTracker` 的知识点掌握度）从前六单元已有玩法里抽 3–5 个小关串成一张图，不新写题。
- 搭配树（新）：连线或画树，数出所有搭配（上衣×裤子）；学生先摆出每种搭配，再数个数；比赛场次用「每两队比一场」的连线图。
- 判定：搭配题判「摆出的搭配集合等于全集」；地图本身不判，只记各小关结果。
- 玩法类型：关卡链。

## ②文件结构与类名
- `lib/build/pairing_judge.dart`：`PairingItem{id, knowledgePointId, prompt, groupA, groupB, mode(product|roundRobin), hint}`；`judgePairing(item, Set<(int,int)> chosen)`；`parsePairingItems`。
- `lib/build/pairing_page.dart`：`PairingPracticePage`（T11）。
- `lib/units/final_map.dart`：`FinalMapPage({required List<MapStage> stages})`；`MapStage{sourcePage(enum PlayKind), itemRange}`；`pickStages(MasteryTracker, List<MapStageCandidate>) → List<MapStage>`（纯函数，按薄弱点排序）。
- 数据：`assets/pep/g3a/data/math-g3-unit07-pairing-items.json`、`math-g3-unit07-map.json`（每关引用的玩法与题范围）。测试：`test/pairing_judge_test.dart`、`test/final_map_test.dart`。

## ③状态管理
`pickStages` 纯函数便于测试；地图页 State 只存当前关与已过的关。

## ④接口
共通同 README §B。题库：搭配新增 `variant: "pairing"`；地图读前六单元已有题，不复制题。

## ⑤数据字段（新课只填）
每关引用的玩法与题范围、搭配对象列表。

## ⑥样板
`lib/units/unit_challenge.dart`与 `lib/build/length_page.dart`。

## ⑦专属测试
- 3×4 搭配集合 12 种，少一种判错；重复点不算；比赛场次 n 队 n(n−1)/2。
- `pickStages` 对全部掌握、全部薄弱、混合三种输入的稳定输出；引用不存在的玩法抛 `FormatException`。
- 一次通过全部小关给结业称号的事件名只发一次。

## ⑧成长主线（不实现）
产出：本册结业称号、特别荣誉（全单元考场一次通过）；读取：前六单元全部「已学会」。事件名 `math.final.volume_done`。
