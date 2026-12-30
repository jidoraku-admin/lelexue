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

## 知识点编码：kp-map 与服务端对齐（总监 12-30）
现状（代码核对）：
- 数学：kp-map 的点本来就是服务端码 `math.g3.v1.uNN.kNNN`，无需映射；新增缺口点续编。
- 英语：kp-map 用 `en.g3a.uNN.<part>.<slug>`，服务端和掌握记录用 `english.g3.v1.uNN.kNNN`，两套。
- 化学：kp-map 用 `KP-001…`，服务端用 `chemistry.g9.v1.uNN.kNNN`，两套，kp-map 里没有对应关系。
- 物理：kp-map 用教材序号 `ref`（如 1.1.1），服务端 `physics.g8.v1.uNN.kNNN`，两套；growth.dart 里的「来源键 p1～p9→k001～」是装备用的另一种对应，不等于教材点。
- 语文：kp-map 以教材条目→productIds 为主，没有点编码；服务端 `chinese.g3.v1.uNN.kNNN` 与字词题库已有，须先给每个点编号再映射。

统一做法（五科一样，单元考试也用同一份）：
1. 服务端编码为准；每册一份映射 `docs/data/<科>-<版本册>-kp-idmap.json`：`{"subject","edition","map":[{"mapId","serviceId","class"}]}`，一对一，核心点（A 类）不合并。
2. kp-map 里新增而服务端没有的点，在该单元已有最大 k 序号之后续编，不占用旧号。
3. 检查：`python3 scripts/check_kp_idmap.py <映射文件> --kpmap <kp-map 文件>`（唯一性、格式、完整性）；英语、化学、物理已支持，语文待先编点号。
4. 掌握记录、`SamePointQuestions`、课末登记复习、单元考试全部只用 serviceId；kp-map 的旧码只用来对教材。
