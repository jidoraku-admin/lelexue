package jidoraku.lelexue.dataplatform;

import java.time.Clock;
import java.time.Duration;
import java.util.function.Consumer;

/**
 * 轮询发布（至少一次）：先以租约认领，再投递；投递成功才标记为已发布；失败累计，超过上限进入死信，由数据平台负责人查看。
 * 租约被他人接管时，本实例的回写不生效（消费端去重兜底，见 multi-instance-polling.md §3）。
 */
public final class OutboxPublisher {

    /** 默认租约时长 60 秒（0037，设计 §8）。 */
    public static final Duration DEFAULT_LEASE = Duration.ofSeconds(60);

    private final OutboxStore store;
    private final Consumer<MasteryChangedEvent> transport;
    private final int batchSize;
    private final int maxAttempts;
    private final Clock clock;
    private final String instanceId;
    private final Duration lease;

    public OutboxPublisher(OutboxStore store, Consumer<MasteryChangedEvent> transport,
                           int batchSize, int maxAttempts, Clock clock) {
        this(store, transport, batchSize, maxAttempts, clock, "single", DEFAULT_LEASE);
    }

    public OutboxPublisher(OutboxStore store, Consumer<MasteryChangedEvent> transport,
                           int batchSize, int maxAttempts, Clock clock, String instanceId, Duration lease) {
        if (batchSize < 1 || maxAttempts < 1) {
            throw new IllegalArgumentException("batchSize 与 maxAttempts 必须大于 0");
        }
        this.store = store;
        this.transport = transport;
        this.batchSize = batchSize;
        this.maxAttempts = maxAttempts;
        this.clock = clock;
        this.instanceId = instanceId;
        this.lease = lease;
    }

    /** 执行一轮，返回本轮成功投递并回写的条数。 */
    public int pollOnce() {
        int sent = 0;
        for (OutboxRecord r : store.claim(instanceId, batchSize, clock.instant(), lease)) {
            try {
                transport.accept(r.event());
                if (store.markSent(r.event().eventId(), instanceId, clock.instant())) sent++;
            } catch (RuntimeException e) {
                store.markFailed(r.event().eventId(), instanceId, String.valueOf(e.getMessage()), maxAttempts, clock.instant());
            }
        }
        return sent;
    }
}
