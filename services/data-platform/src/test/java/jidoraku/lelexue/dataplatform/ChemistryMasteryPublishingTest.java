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
 * D-18d：化学掌握事件接入（发布端，供化学 C1-07-b 学习进度页读取）。使用真实的
 * mastery-rules/chemistry.json（D-06d），经 MysqlMasteryService 判定 → 发件箱 → OutboxPublisher →
 * 消费端去重，验证 MasteryChanged 字段与 eventId（D-21）。
 */
class ChemistryMasteryPublishingTest {

    private static final Instant T0 = Instant.parse("2026-12-12T10:00:00Z");
    private static final Clock CLOCK = Clock.fixed(T0, ZoneOffset.UTC);
    private static final KnowledgePointId KP = new KnowledgePointId("chemistry.g9.v1.u01.k001");
    private static final String EVENT_ID_1 = "chemistry:s1:chemistry.g9.v1.u01.k001:1";

    private DataSource ds;
    private MysqlMasteryService svc;

    @BeforeEach
    void setUp() throws Exception {
        ds = MysqlTestDatabase.reset();
        List<MasteryRule> rules = MasteryRuleLoader.load(
                Path.of("src/main/resources/mastery-rules/chemistry.json"));
        svc = new MysqlMasteryService(ds, CLOCK, rules);
    }

    private AnswerAttempt answer(boolean correct, int sec) {
        return new AnswerAttempt("att-" + sec, correct, "any", T0.plusSeconds(sec));
    }

    @Test
    void fifthCorrectAnswerPublishesLevel1EventWithAgreedFields() {
        List<MasteryChangedEvent> all = new ArrayList<>();
        for (int i = 0; i < 5; i++) all.addAll(svc.record("s1", KP, answer(true, i)));
        assertFalse(all.isEmpty());
        MasteryChangedEvent e = all.stream().filter(x -> x.level() == 1).findFirst().orElseThrow();
        assertEquals(EVENT_ID_1, e.eventId());
        assertEquals("s1", e.userId());
        assertEquals("chemistry", e.subject());
        assertEquals(KP, e.knowledgePointId());
        assertEquals(T0, e.achievedAt());
        assertTrue(all.stream().noneMatch(x -> x.level() == 3), "3★ 由间隔复习判定，不在此发布");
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
        assertEquals(1, count("SELECT COUNT(*) FROM outbox_event WHERE event_id = '" + EVENT_ID_1 + "'"));

        JdbcConsumerDedupe consumer = new JdbcConsumerDedupe(ds, CLOCK);
        List<MasteryChangedEvent> granted = new ArrayList<>();
        OutboxPublisher p = new OutboxPublisher(new JdbcOutboxStore(ds),
                e -> {
                    if (consumer.accept(e)) granted.add(e);
                }, 10, 3, CLOCK);
        int first = p.pollOnce();
        assertTrue(first >= 1);
        assertEquals(0, p.pollOnce());
        assertEquals(first, granted.size());
        assertEquals(1, granted.stream().filter(e -> EVENT_ID_1.equals(e.eventId())).count());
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
