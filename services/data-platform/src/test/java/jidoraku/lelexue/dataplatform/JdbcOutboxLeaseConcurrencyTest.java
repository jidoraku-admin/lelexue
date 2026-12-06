package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.time.Duration;
import java.time.Instant;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

/** D-04b：MySQL 8 上的多实例租约认领（multi-instance-polling.md §6）。 */
class JdbcOutboxLeaseConcurrencyTest {

    private static final Instant T0 = Instant.parse("2026-12-05T10:00:00Z");
    private static final Duration LEASE = Duration.ofSeconds(60);
    private JdbcOutboxStore store;

    @BeforeEach
    void setUp() {
        DataSource ds = MysqlTestDatabase.reset();
        store = new JdbcOutboxStore(ds);
    }

    private static MasteryChangedEvent ev(String id) {
        return new MasteryChangedEvent(id, "u1", "math", new KnowledgePointId("math.g3.v1.u01.k001"), 1, T0);
    }

    private static Set<String> ids(List<OutboxRecord> rs) {
        Set<String> s = new HashSet<>();
        rs.forEach(r -> s.add(r.event().eventId()));
        return s;
    }

    @Test
    void concurrentClaimsAreDisjointAndCoverBatch() throws Exception {
        int total = 20;
        for (int i = 0; i < total; i++) store.append(ev(String.format("e%02d", i)), T0.plusMillis(i));
        CountDownLatch start = new CountDownLatch(1);
        ExecutorService pool = Executors.newFixedThreadPool(2);
        try {
            Future<List<OutboxRecord>> a = pool.submit(() -> {
                start.await();
                return store.claim("A", 12, T0, LEASE);
            });
            Future<List<OutboxRecord>> b = pool.submit(() -> {
                start.await();
                return store.claim("B", 12, T0, LEASE);
            });
            start.countDown();
            Set<String> sa = ids(a.get(30, TimeUnit.SECONDS));
            Set<String> sb = ids(b.get(30, TimeUnit.SECONDS));
            Set<String> inter = new HashSet<>(sa);
            inter.retainAll(sb);
            assertTrue(inter.isEmpty(), "两实例认领结果相交：" + inter);
            Set<String> union = new HashSet<>(sa);
            union.addAll(sb);
            assertEquals(total, union.size());
        } finally {
            pool.shutdownNow();
        }
    }

    @Test
    void expiredLeaseCanBeReclaimed() {
        store.append(ev("e1"), T0);
        assertEquals(1, store.claim("A", 10, T0, LEASE).size());
        assertTrue(store.claim("B", 10, T0.plusSeconds(30), LEASE).isEmpty());
        assertEquals(1, store.claim("B", 10, T0.plusSeconds(61), LEASE).size());
        assertTrue(store.markSent("e1", "B", T0.plusSeconds(62)));
        assertTrue(store.pending(10).isEmpty());
    }

    @Test
    void takenOverOwnerWriteBackAffectsNoRowAndKeepsNewOwnerState() {
        store.append(ev("e1"), T0);
        store.claim("A", 10, T0, LEASE);
        Instant later = T0.plusSeconds(61);
        store.claim("B", 10, later, LEASE);
        assertFalse(store.markSent("e1", "A", later));
        assertFalse(store.markFailed("e1", "A", "late", 5, later));
        List<OutboxRecord> p = store.pending(10);
        assertEquals(1, p.size());
        assertEquals(OutboxRecord.Status.PENDING, p.get(0).status());
        assertTrue(store.markSent("e1", "B", later));
    }
}
