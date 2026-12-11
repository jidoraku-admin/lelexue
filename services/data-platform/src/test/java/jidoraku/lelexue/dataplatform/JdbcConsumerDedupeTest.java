package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class JdbcConsumerDedupeTest {

    private static final Instant T0 = Instant.parse("2026-11-22T10:00:00Z");
    private static final Clock CLOCK = Clock.fixed(T0, ZoneOffset.UTC);
    private DataSource ds;

    @BeforeEach
    void setUp() {
        ds = MysqlTestDatabase.reset();
    }

    private static MasteryChangedEvent ev(String eventId, String user, int level) {
        return new MasteryChangedEvent(eventId, user, "math", new KnowledgePointId("math.g3.v1.u01.k001"), level, T0);
    }

    @Test
    void redeliveredEventIsIgnored() {
        JdbcConsumerDedupe d = new JdbcConsumerDedupe(ds, CLOCK);
        assertTrue(d.accept(ev("e1", "u1", 1)));
        assertFalse(d.accept(ev("e1", "u1", 1)));
    }

    @Test
    void sameBusinessKeyWithNewEventIdGrantsOnlyOnce() {
        JdbcConsumerDedupe d = new JdbcConsumerDedupe(ds, CLOCK);
        assertTrue(d.accept(ev("e1", "u1", 1)));
        assertFalse(d.accept(ev("e2", "u1", 1)));
    }

    @Test
    void differentLevelGrantsAgain() {
        JdbcConsumerDedupe d = new JdbcConsumerDedupe(ds, CLOCK);
        assertTrue(d.accept(ev("e1", "u1", 1)));
        assertTrue(d.accept(ev("e2", "u1", 2)));
    }

    @Test
    void sameKnowledgePointDifferentUserOrSubjectGrantsSeparately() {
        JdbcConsumerDedupe d = new JdbcConsumerDedupe(ds, CLOCK);
        assertTrue(d.accept(ev("e1", "u1", 1)));
        assertTrue(d.accept(ev("e2", "u2", 1)), "不同用户各自发放");
        MasteryChangedEvent chem = new MasteryChangedEvent("e3", "u1", "chemistry",
                new KnowledgePointId("chemistry.g9.v1.u01.k001"), 1, T0);
        assertTrue(d.accept(chem), "不同学科各自发放");
    }

    @Test
    void concurrentDuplicateDeliveryGrantsExactlyOnce() throws Exception {
        int n = 8;
        java.util.concurrent.ExecutorService pool = java.util.concurrent.Executors.newFixedThreadPool(n);
        java.util.concurrent.CountDownLatch go = new java.util.concurrent.CountDownLatch(1);
        java.util.List<java.util.concurrent.Future<Boolean>> results = new java.util.ArrayList<>();
        for (int i = 0; i < n; i++) {
            // 一半同 eventId 重投，一半新 eventId 同业务键，都只能发放一次
            String id = i % 2 == 0 ? "e1" : "e-other-" + i;
            results.add(pool.submit(() -> {
                go.await();
                return new JdbcConsumerDedupe(ds, CLOCK).accept(ev(id, "u1", 1));
            }));
        }
        go.countDown();
        int granted = 0;
        for (java.util.concurrent.Future<Boolean> f : results) {
            if (f.get(30, java.util.concurrent.TimeUnit.SECONDS)) granted++;
        }
        pool.shutdown();
        assertEquals(1, granted, "并发重投下经验只能发放一次");
    }

    @Test
    void dedupeSurvivesRestart() {
        assertTrue(new JdbcConsumerDedupe(ds, CLOCK).accept(ev("e1", "u1", 1)));
        JdbcConsumerDedupe afterRestart = new JdbcConsumerDedupe(ds, CLOCK);
        assertFalse(afterRestart.accept(ev("e1", "u1", 1)), "重启后同一 eventId 不得再次处理");
        assertFalse(afterRestart.accept(ev("e9", "u1", 1)), "重启后同一业务键不得再次发放");
    }
}
