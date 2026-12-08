package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.nio.file.Path;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

/**
 * D-13：与英语 10.4（EN-T-207）联调。payload 字段与 apps/english 的 masteryChangedPayload 一致
 * （userId、subject、knowledgePointId、level、achievedAt，不含 eventId；achievedAt 为 Dart toIso8601String 的 UTC 毫秒格式）。
 * 验证：平台生成的 eventId 与 payload 业务键一致；平台实发事件与英语端上报字段一致；
 * 英语端重试同一条（至少一次投递）时，消费端只处理一次。
 */
class EnglishMasteryIntegrationTest {

    private static final Instant T0 = Instant.parse("2026-12-08T10:00:00Z");
    private static final Clock CLOCK = Clock.fixed(T0, ZoneOffset.UTC);
    private static final String KP = "english.g3.v1.u01.k001";

    private DataSource ds;
    private MysqlMasteryService svc;

    @BeforeEach
    void setUp() throws Exception {
        ds = MysqlTestDatabase.reset();
        svc = new MysqlMasteryService(ds, CLOCK, MasteryRuleLoader.load(
                Path.of("src/main/resources/mastery-rules/english.json")));
    }

    /** 英语端实发 payload 的样例（字段集与 apps/english/lib/domain/mastery.dart 一致）。 */
    private static Map<String, Object> englishPayload() {
        Map<String, Object> p = new HashMap<>();
        p.put("userId", "s1");
        p.put("subject", "english");
        p.put("knowledgePointId", KP);
        p.put("level", 2);
        p.put("achievedAt", "2026-12-08T10:00:00.000Z");
        return p;
    }

    /** 平台按 payload 重建事件：eventId 由平台生成（D-21），不信任客户端。 */
    private static MasteryChangedEvent fromPayload(Map<String, Object> p) {
        KnowledgePointId kp = new KnowledgePointId((String) p.get("knowledgePointId"));
        String subject = (String) p.get("subject");
        String userId = (String) p.get("userId");
        int level = (Integer) p.get("level");
        return new MasteryChangedEvent(MasteryEventIds.of(subject, userId, kp, level),
                userId, subject, kp, level, Instant.parse((String) p.get("achievedAt")));
    }

    @Test
    void payloadFieldSetMatchesAgreedContractWithoutEventId() {
        assertEquals(Set.of("userId", "subject", "knowledgePointId", "level", "achievedAt"),
                englishPayload().keySet());
    }

    @Test
    void platformPublishedEventMatchesWhatEnglishReports() {
        List<MasteryChangedEvent> all = new ArrayList<>();
        KnowledgePointId kp = new KnowledgePointId(KP);
        for (int i = 0; i < 5; i++) {
            all.addAll(svc.record("s1", kp, new AnswerAttempt("att-" + i, true, "use", T0.plusSeconds(i))));
        }
        assertEquals(1, all.size());
        MasteryChangedEvent fromEnglish = fromPayload(englishPayload());
        MasteryChangedEvent published = all.get(0);
        assertEquals(fromEnglish.eventId(), published.eventId());
        assertEquals(fromEnglish.businessKey(), published.businessKey());
    }

    @Test
    void englishRetryOfSamePayloadIsGrantedOnce() {
        JdbcConsumerDedupe consumer = new JdbcConsumerDedupe(ds, CLOCK);
        assertTrue(consumer.accept(fromPayload(englishPayload())));
        assertFalse(consumer.accept(fromPayload(englishPayload())));
        // 重试时 achievedAt 不同（客户端重新打点）仍视为同一业务键
        Map<String, Object> retried = englishPayload();
        retried.put("achievedAt", "2026-12-08T10:05:00.000Z");
        assertFalse(consumer.accept(fromPayload(retried)));
    }

    @Test
    void differentLevelOrStudentIsNotDeduped() {
        JdbcConsumerDedupe consumer = new JdbcConsumerDedupe(ds, CLOCK);
        assertTrue(consumer.accept(fromPayload(englishPayload())));
        Map<String, Object> other = englishPayload();
        other.put("userId", "s2");
        assertTrue(consumer.accept(fromPayload(other)));
        Map<String, Object> l1 = englishPayload();
        l1.put("level", 1);
        assertTrue(consumer.accept(fromPayload(l1)));
    }
}
