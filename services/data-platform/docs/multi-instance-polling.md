# 数据平台：发件箱多实例轮询设计（F4，设计文档）

关联：#92（F4，11-26 派发第 4 项；11-28 清单第一批）、0015、`src/main/java/.../JdbcOutboxStore.java`、`OutboxPublisher.java`。
状态：设计草案，仅文档，不含代码。单实例部署期间不实现（11-28 清单暂缓项）。
记录人：数据平台（【开发｜数据平台｜#92】）

## 1. 现状与问题

- `OutboxPublisher.pollOnce()` 调用 `store.pending(batchSize)`，其 SQL 为 `SELECT ... WHERE status='PENDING' ORDER BY created_at, event_id LIMIT ?`，没有任何加锁。
- 单实例下没有问题。两个实例同时轮询时，会读到同一批 PENDING 记录，同一事件被投递两次，`markFailed` 的 `attempts` 计数也会互相覆盖。
- 投递语义本就是至少一次，消费端以 `consumer_processed_event` 与 `consumer_grant` 在同一事务内去重（V1 迁移），所以重复投递不会重复发放经验。问题在于浪费投递、计数不准，以及失去“单条只发一次”的运维预期。因此多实例需要“认领”机制，而不是依赖消费端兜底。

## 2. 候选方案

| 方案 | 做法 | 优点 | 缺点 |
| --- | --- | --- | --- |
| A. 行锁认领 | 短事务内 `SELECT ... FOR UPDATE SKIP LOCKED LIMIT n`，锁定后标记认领，提交事务，再投递 | 实现简单；MySQL 8 原生支持 | 只能保护“选中”这一瞬间；若投递期间实例崩溃，记录没有可过期的归属信息，需另外补救 |
| B. 租约（lease） | 新增 `lease_owner`、`lease_until` 列；认领时 `UPDATE ... SET lease_owner=?, lease_until=now+T WHERE status='PENDING' AND (lease_until IS NULL OR lease_until < now) ORDER BY created_at, event_id LIMIT n` | 崩溃后租约到期自动可被其他实例认领；不占长事务 | 需要 V3 迁移加列；租约时长需要配置 |
| C. 分片 | 按 `hash(event_id) mod N` 分配实例 | 无竞争 | 实例数变化需重分片；某实例停机时其分片停止，需另有接管逻辑 |

## 3. 推荐：A 与 B 组合（短事务 + 租约）

1. 认领（短事务）：`SELECT event_id FROM outbox_event WHERE status='PENDING' AND (lease_until IS NULL OR lease_until < ?) ORDER BY created_at, event_id LIMIT ? FOR UPDATE SKIP LOCKED`，随后对选中行 `UPDATE ... SET lease_owner=?, lease_until=?`，提交。
2. 投递：事务外调用 `transport`，与现在一致。
3. 结果回写：`markSent` / `markFailed` 的 WHERE 条件加上 `lease_owner = ?`。若租约已被他人接管，更新行数为 0，本实例放弃该条结果（消费端去重兜底）。
4. 崩溃恢复：租约到期后，任何实例都可以重新认领。
5. 清理：`purge` 的 DELETE 对多实例天然幂等，无需改动。

选择组合而非单独 A，是因为投递期间的崩溃必须可恢复；选择组合而非单独 B，是因为认领的选取要避免两个实例选中同一批行。

## 4. 参数建议（待总监定稿）

- 租约时长 `lease_seconds`：默认 60 秒，需大于单批投递的最长耗时（当前投递为进程内调用，远小于该值）。
- 批量 `batchSize` 沿用现有配置。
- 轮询间隔沿用现有配置。

## 5. 对现有代码的改动范围（实现时，不在本次）

- V3 迁移：`outbox_event` 增加 `lease_owner VARCHAR(64) NULL`、`lease_until DATETIME(3) NULL`，并增加 `(status, lease_until)` 索引。
- `JdbcOutboxStore`：新增 `claim(instanceId, n, now, leaseSeconds)`；`markSent`、`markFailed` 增加 `instanceId` 条件。`OutboxStore` 接口需同步，`InMemoryOutboxStore` 实现相同语义。
- `OutboxPublisher`：`pollOnce()` 改为先认领再投递。
- 不改动 `packages/shared/`、`apps/*`、学科目录。事件字段不变。

## 6. 测试方案（实现时）

- 集成（MySQL 8，同 `MysqlTestDatabase`）：两个连接并发认领同一批 PENDING，断言两者结果不相交，且合计等于批量内记录数。
- 崩溃恢复：实例 A 认领后不回写，将 `lease_until` 推到过去，实例 B 可以重新认领并成功投递。
- 租约被接管后，A 的 `markSent` 更新行数为 0，且不改变 B 的状态。
- 与消费端去重组合：同一事件被投递两次，经验只发放一次（已有 `JdbcConsumerDedupe` 测试覆盖，复用）。
- 通过标准：`mvn -B test` 全部通过，并在 PR 中附完整输出与 MySQL 版本。Testcontainers 路径以 CI 结果为准。

## 7. 限制与不保证的内容

- 跨实例的投递顺序不保证。`ORDER BY created_at` 只是尽力而为。消费端是幂等的，不依赖顺序；若将来出现依赖顺序的消费方，需另行立项。
- 租约到期后的重投递可能与原投递同时发生，因此必须依赖消费端去重，不能假定“只投递一次”。

## 8. 待总监确认

1. 是否接受 A+B 组合作为多实例方案。
2. 租约时长默认 60 秒是否可接受。
3. 实现时机：单实例期间不做（与 11-28 清单一致），在部署第二个实例之前立项。
