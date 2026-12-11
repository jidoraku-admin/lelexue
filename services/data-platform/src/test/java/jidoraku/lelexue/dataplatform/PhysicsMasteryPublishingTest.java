package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.nio.file.Path;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.List;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

/**
 * D-18c：物理掌握事件接入（发布端）。使用真实的 apps/physics/mastery-rules/physics.json（D-06c），
 * 经 MysqlMasteryService 判定 → 发件箱 → OutboxPublisher → 消费端去重，
 * 验证 MasteryChanged 字段与 eventId（D-21）。
 */
class PhysicsMasteryPublishingTest {

    private static final Instant T0 = Instant.parse("2026-12-12T10:00:00Z");
    private static final Clock CLOCK = Clock.fixed(T0, ZoneOffset.UTC);
    private static final KnowledgePointId KP = new KnowledgePointId("physics.g8.v1.u01.k001");
    private static final String EVENT_ID = "physics:s1:physics.g8.v1.u01.k001:1";

    private DataSource ds;
    private MysqlMasteryService svc;

    @BeforeEach
    void setUp() throws Exception {
        ds = MysqlTestDatabase.reset();
        List<MasteryRule> rules = MasteryRuleLoader.load(
                Path.of("../../apps/physics/mastery-rules/physics.json"));
        svc = new MysqlMasteryService(ds, CLOCK, rules);
    }

    private AnswerAttempt answer(boolean correct, int sec) {
        return new AnswerAttempt("att-" + sec, correct, "any", T0.plusSeconds(sec));
    }

    @Test
    void fifthCorrectAnswerPublishesOneLevel1EventWithAgreedFields() {
        List<MasteryChangedEvent> all = new ArrayList<>();
        for (int i = 0; i < 5; i++) all.addAll(svc.record("s1", KP, answer(true, i)));
        assertEquals(1, all.size());
        MasteryChangedEvent e = all.get(0);
        assertEquals(EVENT_ID, e.eventId());
        assertEquals("s1", e.userId());
        assertEquals("physics", e.subject());
        assertEquals(KP, e.knowledgePointId());
        assertEquals(1, e.level());
        assertEquals(T0, e.achievedAt());
    }

    @Test
    void belowThresholdPublishesNothing() {
        boolean[] r = {true, true, true, false, false};
        List<MasteryChangedEvent> all = new ArrayList<>();
        for (int i = 0; i < r.length; i++) all.addAll(svc.record("s1", KP, answer(r[i], i)));
        assertTrue(all.isEmpty());
        assertEquals(0, count("SELECT COUNT(*) FROM outbox_event"));
    }

    @Test
    void publishedEventReachesConsumerExactlyOnceDespiteRetries() {
        for (int i = 0; i < 5; i++) svc.record("s1", KP, answer(true, i));
        svc.record("s1", KP, answer(true, 4)); // 重复提交同一 attemptId
        for (int i = 5; i < 8; i++) svc.record("s1", KP, answer(true, i)); // 继续答题不再发布
        assertEquals(1, count("SELECT COUNT(*) FROM outbox_event WHERE event_id = '" + EVENT_ID + "'"));

        JdbcConsumerDedupe consumer = new JdbcConsumerDedupe(ds, CLOCK);
        List<MasteryChangedEvent> granted = new ArrayList<>();
        OutboxPublisher p = new OutboxPublisher(new JdbcOutboxStore(ds),
                e -> {
                    if (consumer.accept(e)) granted.add(e);
                }, 10, 3, CLOCK);
        assertEquals(1, p.pollOnce());
        assertEquals(0, p.pollOnce());
        assertEquals(1, granted.size());
        assertEquals(EVENT_ID, granted.get(0).eventId());
    }

    private int count(String sql) {
        try (var c = ds.getConnection(); var ps = c.prepareStatement(sql); var rs = ps.executeQuery()) {
            rs.next();
            return rs.getInt(1);
        } catch (java.sql.SQLException e) {
            throw new IllegalStateException(e);
        }
    }
}
