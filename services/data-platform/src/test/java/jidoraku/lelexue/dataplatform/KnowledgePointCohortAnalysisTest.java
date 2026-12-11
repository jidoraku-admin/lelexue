package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import javax.sql.DataSource;
import org.junit.jupiter.api.Test;

class KnowledgePointCohortAnalysisTest {

    private static final Instant T0 = Instant.parse("2026-12-11T10:00:00Z");

    @Test
    void aggregatesCohortAndSuppressesSmallGroups() {
        DataSource ds = MysqlTestDatabase.reset();
        MysqlMasteryService svc = new MysqlMasteryService(ds, Clock.fixed(T0, ZoneOffset.UTC), List.of(
                new MasteryRule("math", 1, null, new BigDecimal("0.8"), 5, WindowKind.ATTEMPT)));
        KnowledgePointId k1 = new KnowledgePointId("math.g3.v1.u01.k001");
        KnowledgePointId k2 = new KnowledgePointId("math.g3.v1.u01.k002");
        for (int u = 0; u < 3; u++) {
            for (int i = 0; i < 5; i++) {
                svc.record("u" + u, k1, new AnswerAttempt("a" + i, true, null, T0.plusSeconds(i)));
            }
        }
        svc.record("u0", k2, new AnswerAttempt("b0", false, null, T0));

        List<KnowledgePointCohortAnalysis.Row> rows = new KnowledgePointCohortAnalysis(ds, 3).bySubject("math");
        assertEquals(1, rows.size());
        KnowledgePointCohortAnalysis.Row r = rows.get(0);
        assertEquals(k1.value(), r.knowledgePointId());
        assertEquals(3, r.learners());
        assertEquals(15, r.attempts());
        assertEquals(15, r.correct());
        assertEquals(1.0, r.accuracy());
        assertEquals(List.of(3, 0, 0), r.levelCounts());

        assertTrue(new KnowledgePointCohortAnalysis(ds).bySubject("math").isEmpty());
        assertTrue(new KnowledgePointCohortAnalysis(ds, 1).bySubject("english").isEmpty());
    }

    @Test
    void rejectsInvalidArguments() {
        assertThrows(IllegalArgumentException.class, () -> new KnowledgePointCohortAnalysis(null, 0));
        assertThrows(IllegalArgumentException.class, () -> new KnowledgePointCohortAnalysis(null).bySubject(""));
    }
}
