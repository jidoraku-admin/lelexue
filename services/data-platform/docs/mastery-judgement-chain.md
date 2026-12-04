# 掌握判定链路（最小切片定稿，D-09）

【开发｜数据平台｜#92】依据：WBS `docs/planning/wbs-data-platform.md` D-09（数据-02）；0030 第 14 条；0037 定稿。本文按 main 上 D-09a 的实现（`MasteryEvaluator`、`MysqlMasteryService`）如实描述，不引入新规则。数值由各学科规则文件提供（`MASTERY_RULES.md`）。

## 1. 链路（一次作答）

1. 入口：`MysqlMasteryService.record(userId, knowledgePointId, AnswerAttempt)`。`AnswerAttempt` 含 `attemptId`（幂等键）、`correct`、`itemType`、`answeredAt`。
2. 事务外校验：各字段非空与长度上限；对本学科每条规则预生成 eventId 并校验长度。超限直接拒绝，不写任何记录。
3. 事务内：
   - 插入 `mastery_attempt`；`attemptId` 重复则不写入、不计数、不发布，返回首次提交产生的事件（可能为空）。
   - 读取该用户该知识点的全部作答（按 `answered_at, id` 升序）。
   - 对本学科每条规则调用 `MasteryEvaluator.satisfied`；满足的规则，用 `MasteryEventIds.of` 生成 eventId（`<subject>:<userId>:<knowledgePointId>:<level>`，0029 第 5 条）。
   - `markPublished` 对 (用户, 知识点, 等级) 只成功一次；成功才在同一事务内写发件箱（D-08）。同一等级不会重复发布。
4. 提交后由 `OutboxPublisher` 异步投递；消费端用 eventId 去重（`ConsumerGate`）。

## 2. 判定语义（1★、2★）

- `metric = accuracy`：先按 `itemType` 过滤（规则 `itemType` 为空则不过滤）。
  - `window = all`：过滤后全部作答，数量须 ≥ `minCount`。
  - `window = attempt`：取过滤后最近 `minCount` 题；不足 `minCount` 题则不满足。
  - 满足条件：`correct / n ≥ threshold`，用 `BigDecimal` 比较，无浮点误差。
- 3★（`spaced_review_pass`）实现已在 main（D-02），英语第一单元不使用；化学见 D-25。
- 每个等级独立判定；达到高等级不要求先发布低等级事件。

## 3. 事件字段（MasteryChanged v1，S-07）

`eventId`、`userId`、`subject`、`knowledgePointId`（`<subject>.g<grade>.v<volume>.u<unit>.k<seq>`）、`level`（1–3）、`achievedAt`（服务端时钟）。`knowledgePointId` 的学科必须与 `subject` 一致。经验发放业务唯一键为 (userId, subject, knowledgePointId, level)。

## 4. 英语第一单元边界

- 知识点编码采用英语 0029 第 4 条格式（D-12a 已完成）。
- 规则文件 `mastery-rules/english.json` 由英语在 D-23 提交；本平台只审核格式。
- 回归（D-09b）在 D-23 完成后用该规则文件与样例答题执行；发布端接入为 D-13a，联调为 D-13。
- `achievedAt` 取服务端判定时刻，不取客户端 `answeredAt`；客户端时间只参与间隔复习的自然日（UTC）计算。
