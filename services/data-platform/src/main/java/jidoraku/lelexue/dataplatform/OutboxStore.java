package jidoraku.lelexue.dataplatform;

import java.time.Duration;
import java.time.Instant;
import java.util.List;

/**
 * 发件箱存储（方案 C，见草案第 5 节）。第一切片用内存实现，后续替换为库内表，语义保持不变。
 */
public interface OutboxStore {

    /** 与业务写入同一事务写入一条待发布事件。重复 eventId 不重复写入。 */
    void append(MasteryChangedEvent event, Instant now);

    /** 取出待发布记录（按 createdAt 升序，未发布且未进入死信）。 */
    List<OutboxRecord> pending(int limit);

    void markSent(String eventId, Instant now);

    /** 记录一次失败；超过最大次数则进入死信。 */
    void markFailed(String eventId, String reason, int maxAttempts, Instant now);

    /**
     * 多实例认领：取出待发布且无有效租约的记录，并以 instanceId 持有租约 lease 时长。
     * 默认实现不加租约（单实例）。
     */
    default List<OutboxRecord> claim(String instanceId, int limit, Instant now, Duration lease) {
        return pending(limit);
    }

    /** 仅当租约仍属于 instanceId 时标记已发布；返回是否生效（false 表示租约已被接管）。 */
    default boolean markSent(String eventId, String instanceId, Instant now) {
        markSent(eventId, now);
        return true;
    }

    /** 仅当租约仍属于 instanceId 时记录失败；返回是否生效。 */
    default boolean markFailed(String eventId, String instanceId, String reason, int maxAttempts, Instant now) {
        markFailed(eventId, reason, maxAttempts, now);
        return true;
    }

    /** 按保留期清理：保留期由 RetentionPolicy 配置，默认已发布 7 天、死信 30 天（0037）。 */
    void purge(Instant now);

    List<OutboxRecord> deadLetters();
}
