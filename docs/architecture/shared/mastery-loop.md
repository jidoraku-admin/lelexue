# 每课掌握闭环（S-83-a）

依据：docs/planning/mastery-audit/standard.md（v2）M5、M6；Refs #8148。代码：`packages/shared/lib/mastery_loop/mastery_loop.dart`，出口 `package:shared/mastery_loop.dart`。纯逻辑，不读时钟、不读写存储、不读题库。与 #8683 的 `SettlementPanel`、`resolveNext`、`lampLockHint` 配合使用，不改它们。

## 各科要提供的
`SamePointQuestions = List<String> Function(String knowledgePointId)`：同一知识点下全部可用题的题号，有序，含首轮题和备用题（备用题池每点至少 2 道）。知识点编号用各科 kp-map 的点号。题上没有知识点标签的科（物理、数学的题号与点号混用）要先补标签（见 MA-203、PH-IN-195）。

## 怎么接
1. 进课开一个 `MasteryRun()`。每次作答：答对 `run.record(PointAnswer(...))`；答错用 `run.onWrong(knowledgePointId, questionId, pool)`，返回 `RetryDecision`。
2. 收到 `RetryDecision` 后：先回到讲该点的那一屏（`knowledgePointId` 定位到屏，不是课首屏），回来后出 `nextQuestionId`。`poolExhausted == true` 时只回看讲解，不要把原题连续重做，并在 PR 里补备用题。
3. 课末 `final s = run.summary(本课全部知识点)`：
   - 结算页 `SettlementPanel(learned: s.toLearnedItems(nameOf))`，没掌握的点显示「还需再练」。
   - 登记复习：`schedules = s.reviewsToRegister(scheduler: DefaultSpacedReviewScheduler(), existing: 已存记录, today: 今天)`，存回各科自己的进度存储。已有记录不重置。
   - 「再来一组」按钮：`run.nextGroup(lessonPoints:, pool:)` 只给还需再练的点，每点取没做过的题。
4. 不扣血、不倒计时、不惩罚；没掌握也可以继续往下学，课程列表只标「还需再练」（英语 EN-T-804 的口径）。

## 判定口径
- 每点作答 ≥ 3 次（`MasteryParams.minAnswers`，v2 A 类首轮至少 3 道不同题）后，答对率 ≥ 0.8 为已掌握，否则还需再练；不到 3 次为「再练几题就能确认」，不算没掌握。
- 星级仍只来自 MasteryChanged（数据平台判定）；本模块只决定课内该回看什么、课末登记什么复习。
- 各科的 B 类（字词）点按字词组传入，一题考多个点就对每个点各 `record` 一次。

## 各科接入行
EN-T-800/802、MA-204/205/208、CH-231/232、C-IN-284/285、PH-IN-196/198；接口合并后由各科线程接入。

## 分层与并组（kp-tiers）
每册一份 `docs/data/<科>-<册>-kp-tiers.json`，运行时副本放各科 assets 并登记 pubspec，两份逐字一致：
```json
{"subject":"chemistry","edition":"g9a",
 "aware":["chemistry.g9.v1.u01.k012"],
 "groups":{"g01":{"name":"氧气的性质","members":["chemistry.g9.v1.u02.k003","chemistry.g9.v1.u02.k004"]}}}
```
- 编码一律是服务端码（见 kp-idmap.md），不改；`aware` 是了解类，问到一次即算；`groups` 是并组。
- 用法：`MasteryRun.withTiers(MasteryTiers.fromJson(json), history: 之前几轮的作答)`；课末 `summary` 里并组只出一条（组号），登记复习、「再来一组」按组内每个点的服务端码走；结算页名称用 `tiers.nameOf(pointName)`（组号给组名）。
- 判定：组内合计 ≥ 5 次、组内每个点至少答过 1 次、按每题第一次作答的正确率 ≥ 80% 整组掌握（`MasteryParams.groupMinAnswers`、`passRate`）。标准见 standard.md「分层与并组」。
