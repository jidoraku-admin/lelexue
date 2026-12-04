package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.sql.Connection;
import java.sql.ResultSet;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Map;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class JdbcAnalyticsIngestTest {

    private static final Instant T0 = Instant.parse("2026-12-08T10:00:00Z");
    private DataSource ds;
    private JdbcAnalyticsIngest ingest;

    @BeforeEach
    void setUp() {
        ds = MysqlTestDatabase.reset();
        ingest = new JdbcAnalyticsIngest(ds, Clock.fixed(T0, ZoneOffset.UTC));
    }

    private static AnalyticsEvent ev(String id) {
        return new AnalyticsEvent(id, "u1", "english", "practice_submit", "Unit 1",
                Map.of("levelId", "u1-l1", "correct", 8, "total", 10, "passed", true), T0);
    }

    private int count() throws Exception {
        try (Connection c = ds.getConnection();
             ResultSet rs = c.createStatement().executeQuery("SELECT COUNT(*) FROM analytics_event")) {
            rs.next();
            return rs.getInt(1);
        }
    }

    @Test
    void firstIngestStoresAndRedeliveryIsIgnored() throws Exception {
        assertTrue(ingest.ingest(ev("a1")));
        assertFalse(ingest.ingest(ev("a1")));
        assertEquals(1, count());
        assertTrue(ingest.ingest(ev("a2")));
        assertEquals(2, count());
    }

    @Test
    void dedupeSurvivesRestart() throws Exception {
        assertTrue(ingest.ingest(ev("a1")));
        var again = new JdbcAnalyticsIngest(ds, Clock.fixed(T0, ZoneOffset.UTC));
        assertFalse(again.ingest(ev("a1")));
        assertEquals(1, count());
    }

    @Test
    void storesPropsAsStableJson() throws Exception {
        ingest.ingest(ev("a1"));
        try (Connection c = ds.getConnection();
             ResultSet rs = c.createStatement().executeQuery("SELECT props_json FROM analytics_event")) {
            rs.next();
            assertEquals("{\"correct\":8,\"levelId\":\"u1-l1\",\"passed\":true,\"total\":10}", rs.getString(1));
        }
    }

    @Test
    void rejectsPropsOutsideWhitelist() {
        assertThrows(IllegalArgumentException.class, () -> new AnalyticsEvent(
                "a1", "u1", "english", "login", null, Map.of("name", "小明"), T0));
    }

    @Test
    void rejectsUnknownTypeAndOverlongId() {
        assertThrows(IllegalArgumentException.class, () -> new AnalyticsEvent(
                "a1", "u1", "english", "hack", null, Map.of(), T0));
        assertThrows(IllegalArgumentException.class, () -> new AnalyticsEvent(
                "x".repeat(65), "u1", "english", "login", null, Map.of(), T0));
    }

    @Test
    void rejectsNestedPropValue() {
        assertThrows(IllegalArgumentException.class, () -> new AnalyticsEvent(
                "a1", "u1", "english", "login", null, Map.of("source", Map.of("a", 1)), T0));
    }
}
