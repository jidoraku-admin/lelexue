# R10 单元挑战泛化为「考场」

【开发｜数学｜#4438】范围：第 2–7 单元（现仅第 1 单元有样板）。对接 §3.6.2 书院赶考的「单元考场」。通用要求见 [README.md](README.md)。**依赖共通提供考场外壳；开工前先在 #4255 提需求，共通回复接口与排期后再写。**

## ①玩法规则与动手怎么学会
- 考场里按知识点抽样，各玩法各出一题（R1–R7 的操作玩法为主，选择题只作小检查）；通过涨功力，失败可重修，不掉级、不丢装备。
- 取消第 1 单元现有「连续 4 题」的硬取法，改为按数据里的抽样规则取。
- 不计时、不比、不催（0081）。

## ②文件结构与类名
- `lib/units/exam_hall.dart`：`ExamHallPage({required ExamSpec spec, MasteryTracker? tracker, ...})`；`ExamSpec{unitId, picks(List<ExamPick{knowledgePoint, source(PlayKind), count}>), passThreshold, recapHint}`；`sampleExam(ExamSpec, Random) → List<ExamQuestionRef>`（纯函数，传入种子可复现）；`parseExamSpecs(String)`。
- 数据：`assets/pep/g3a/data/math-g3-exam-specs.json`（每单元一份规则）。
- 外壳：由共通提供（接口待 #4255 回复）；数学只提供题抽样与结果页的温习提示。
- 测试：`test/exam_hall_test.dart`、`test/exam_sample_test.dart`。

## ③状态管理
`sampleExam` 纯函数；页面 State 存当前题序与已答结果；通过判定读 `passThreshold`。

## ④接口
共通同 README §B；外壳接口待定，不得自行在 `packages/shared` 里写。题来源：各单元现有 `math.build` 与选择题。

## ⑤数据字段（新课只填）
考场题抽样规则（按知识点数、每题来源玩法）、通过阈值、结果页温习提示（指向哪个知识点）。

## ⑥样板
`lib/units/unit_challenge.dart`（对应 `test/unit_challenge_test.dart`）。

## ⑦专属测试
- 同种子抽样结果相同；每个 `ExamPick` 的 `count` 不超过该知识点题库量，超出抛 `FormatException`。
- 通过阈值边界（刚好、少一题）；失败后「重修」入口存在且不扣分。
- 第 1 单元回归：改造后原挑战行为等价于一份 `ExamSpec`。

## ⑧成长主线（不实现）
产出：本单元通过印记，涨本册功力；一册学完得段。事件名 `math.exam.passed`，由共通 S-62-c 规则表消费。
