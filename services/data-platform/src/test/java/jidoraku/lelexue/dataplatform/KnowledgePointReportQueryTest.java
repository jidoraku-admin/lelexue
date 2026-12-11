package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import javax.sql.DataSource;
import org.junit.jupiter.api.Test;

class KnowledgePointReportQueryTest {

    private static final Instant T0 = Instant.parse("2026-12-11T10:00:00Z");

    @Test
    void summarizesAttemptsCorrectAndHighestLevelPerKnowledgePoint() {
        DataSource ds = MysqlTestDatabase.reset();
        MysqlMasteryService svc = new MysqlMasteryService(ds, Clock.fixed(T0, ZoneOffset.UTC), List.of(
                new MasteryRule("math", 1, null, new BigDecimal("0.8"), 5, WindowKind.ATTEMPT)));
        KnowledgePointId k1 = new KnowledgePointId("math.g3.v1.u01.k001");
        KnowledgePointId k2 = new KnowledgePointId("math.g3.v1.u01.k002");
        for (int i = 0; i < 5; i++) svc.record("u1", k1, new AnswerAttempt("a" + i, true, null, T0.plusSeconds(i)));
        svc.record("u1", k2, new AnswerAttempt("b0", false, null, T0));
        svc.record("u2", k1, new AnswerAttempt("c0", true, null, T0));

        KnowledgePointReportQuery q = new KnowledgePointReportQuery(ds);
        List<KnowledgePointReportQuery.Row> rows = q.byUserAndSubject("u1", "math");
        assertEquals(List.of(
                new KnowledgePointReportQuery.Row(k1.value(), 5, 5, 1),
                new KnowledgePointReportQuery.Row(k2.value(), 1, 0, 0)), rows);
        assertTrue(q.byUserAndSubject("u1", "english").isEmpty());
    }

    @Test
    void rejectsBlankArguments() {
        KnowledgePointReportQuery q = new KnowledgePointReportQuery(null);
        assertThrows(IllegalArgumentException.class, () -> q.byUserAndSubject("", "math"));
        assertThrows(IllegalArgumentException.class, () -> q.byUserAndSubject("u1", null));
    }
}
