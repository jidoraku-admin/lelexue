package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import com.fasterxml.jackson.databind.JsonNode;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class MasterySummaryQueryTest {

    private static final Map<String, String> TOKENS = Map.of("tok-s1", "s1", "tok-s2", "s2", "tok-p1", "p1", "tok-p2", "p2");
    private static final SessionVerifier SESSIONS = t -> Optional.ofNullable(TOKENS.get(t));
    private static final Set<String> LINKS = Set.of("p1>s1");
    private static final GuardianLinks GUARDIANS = (p, s) -> LINKS.contains(p + ">" + s);

    private DataSource ds;
    private MasterySummaryQuery query;

    @BeforeEach
    void setUp() throws Exception {
        ds = MysqlTestDatabase.reset();
        query = new MasterySummaryQuery(SESSIONS, GUARDIANS, ds);
        add("s1", "english", "kp1", 1, "2026-12-10T08:00:00Z");
        add("s1", "english", "kp1", 2, "2026-12-12T08:00:00Z");
        add("s1", "math", "kp9", 1, "2026-12-11T08:00:00Z");
        add("s2", "english", "kp1", 3, "2026-12-13T08:00:00Z");
    }

    private void add(String user, String subject, String kp, int level, String at) throws Exception {
        try (Connection c = ds.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "INSERT INTO outbox_event (event_id, user_id, subject, knowledge_point_id, level, achieved_at, status, created_at, updated_at) "
                             + "VALUES (?,?,?,?,?,?,'PUBLISHED',?,?)")) {
            Timestamp t = Timestamp.from(Instant.parse(at));
            ps.setString(1, subject + ":" + user + ":" + kp + ":" + level);
            ps.setString(2, user);
            ps.setString(3, subject);
            ps.setString(4, kp);
            ps.setInt(5, level);
            ps.setTimestamp(6, t);
            ps.setTimestamp(7, t);
            ps.setTimestamp(8, t);
            ps.executeUpdate();
        }
    }

    private static JsonNode json(String s) throws Exception {
        return AuthedJsonReceiver.MAPPER.readTree(s);
    }

    @Test
    void studentReadsOwnWithHighestLevelPerKnowledgePoint() throws Exception {
        var r = query.fetch("tok-s1", "s1");
        assertEquals(200, r.status());
        JsonNode s = json(r.body()).get("subjects");
        assertEquals(1, s.get("english").size());
        assertEquals(2, s.get("english").get(0).get("level").asInt());
        assertEquals("kp1", s.get("english").get(0).get("knowledgePointId").asText());
        assertEquals("2026-12-12T08:00:00Z", s.get("english").get(0).get("achievedAt").asText());
        assertEquals(1, s.get("math").size());
        assertEquals(3, s.get("english").get(0).size());
    }

    @Test
    void userIdOmittedReadsSelf() throws Exception {
        assertEquals(2, json(query.fetch("tok-s1", null).body()).get("subjects").size());
    }

    @Test
    void parentReadsLinkedStudent() throws Exception {
        var r = query.fetch("tok-p1", "s1");
        assertEquals(200, r.status());
        assertEquals(2, json(r.body()).get("subjects").size());
    }

    @Test
    void parentReadingUnlinkedStudentIs403() {
        assertEquals(403, query.fetch("tok-p1", "s2").status());
        assertEquals(403, query.fetch("tok-p2", "s1").status());
    }

    @Test
    void studentReadingOtherStudentIs403() {
        assertEquals(403, query.fetch("tok-s2", "s1").status());
    }

    @Test
    void missingOrBadTokenIs401() {
        assertEquals(401, query.fetch(null, "s1").status());
        assertEquals(401, query.fetch("", "s1").status());
        assertEquals(401, query.fetch("expired", "s1").status());
    }

    @Test
    void emptyResultIsEmptySubjects() {
        var r = query.fetch("tok-p2", "p2");
        assertEquals(200, r.status());
        assertEquals("{\"subjects\":{}}", r.body());
    }

    @Test
    void verifierOrLinkFailureIs503() {
        assertEquals(503, new MasterySummaryQuery(t -> {
            throw new IllegalStateException("db down");
        }, GUARDIANS, ds).fetch("tok-s1", "s1").status());
        assertEquals(503, new MasterySummaryQuery(SESSIONS, (p, s) -> {
            throw new IllegalStateException("db down");
        }, ds).fetch("tok-p1", "s1").status());
    }

    @Test
    void queryParamIsParsed() {
        assertEquals("s1", MasterySummaryQuery.queryParam("a=1&userId=s1", "userId"));
        assertNull(MasterySummaryQuery.queryParam(null, "userId"));
    }
}
