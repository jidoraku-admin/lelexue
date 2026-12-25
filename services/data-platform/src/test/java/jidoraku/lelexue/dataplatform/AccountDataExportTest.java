package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import com.fasterxml.jackson.databind.JsonNode;
import java.sql.Connection;
import java.sql.Statement;
import java.util.Map;
import java.util.Optional;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class AccountDataExportTest {

    private static final Map<String, String> TOKENS = Map.of("tok-u1", "u1", "tok-u2", "u2", "tok-u3", "u3");
    private static final SessionVerifier SESSIONS = t -> Optional.ofNullable(TOKENS.get(t));

    private DataSource ds;
    private AccountDataExport export;

    @BeforeEach
    void setUp() throws Exception {
        ds = MysqlTestDatabase.reset();
        export = new AccountDataExport(SESSIONS, ds);
        for (String u : new String[] {"u1", "u2"}) seed(u);
        // 他人的推荐奖励行：u1 是推荐人，被推荐人 u2；不应出现在导出里。
        exec("INSERT INTO referral_reward VALUES ('r1','u1','u2','signup','xp',10,'2026-12-01 00:00:00.000','2026-12-01 00:00:00.000')");
    }

    private void seed(String u) throws Exception {
        exec("INSERT INTO mastery_attempt (user_id,subject,knowledge_point_id,attempt_id,item_type,correct,answered_at) "
                + "VALUES ('" + u + "','english','kp1','a1','choice',1,'2026-12-01 10:00:00.000')");
        exec("INSERT INTO mastery_published VALUES ('" + u + "','english','kp1',1,'e-" + u + "','a1','2026-12-01 10:00:01.000')");
        exec("INSERT INTO consumer_grant VALUES ('" + u + "','english','kp1',1,'e-" + u + "','2026-12-01 10:00:02.000')");
        exec("INSERT INTO analytics_event VALUES ('ev-" + u + "','" + u + "','english','practice_submit','U1','{\"correct\":8}',"
                + "'2026-12-01 10:00:03.000','2026-12-01 10:00:04.000')");
        exec("INSERT INTO progress_snapshot VALUES ('" + u + "','U1','{\"stars\":3}','2026-12-01 10:00:05.000')");
    }

    private void exec(String sql) throws Exception {
        try (Connection c = ds.getConnection(); Statement s = c.createStatement()) {
            s.executeUpdate(sql);
        }
    }

    private static JsonNode json(String s) throws Exception {
        return AuthedJsonReceiver.MAPPER.readTree(s);
    }

    @Test
    void ownerGetsAllOwnDataOnly() throws Exception {
        var r = export.export("tok-u1");
        assertEquals(200, r.status());
        JsonNode j = json(r.body());
        assertEquals("u1", j.get("userId").asText());
        assertEquals(1, j.get("attempts").size());
        assertTrue(j.get("attempts").get(0).get("correct").asBoolean());
        assertEquals("2026-12-01T10:00:00Z", j.get("attempts").get(0).get("answeredAt").asText());
        assertEquals(1, j.get("mastery").size());
        assertEquals(1, j.get("mastery").get(0).get("level").asInt());
        assertEquals(1, j.get("grants").size());
        assertEquals(1, j.get("analytics").size());
        assertEquals("ev-u1", j.get("analytics").get(0).get("eventId").asText());
        assertEquals(8, j.get("analytics").get(0).get("props").get("correct").asInt());
        assertEquals(1, j.get("progressSnapshots").size());
        assertEquals(3, j.get("progressSnapshots").get(0).get("progress").get("stars").asInt());
        // 不含他人：u2 的编号与推荐奖励都不出现。
        assertFalse(r.body().contains("u2"));
        assertFalse(r.body().contains("r1"));
    }

    @Test
    void noDataIsEmptyArrays() throws Exception {
        var r = export.export("tok-u3");
        assertEquals(200, r.status());
        JsonNode j = json(r.body());
        for (String k : new String[] {"attempts", "mastery", "grants", "analytics", "progressSnapshots"}) {
            assertEquals(0, j.get(k).size(), k);
        }
    }

    @Test
    void missingOrBadTokenIs401() {
        assertEquals(401, export.export(null).status());
        assertEquals(401, export.export("").status());
        assertEquals(401, export.export("expired").status());
    }

    @Test
    void verifierFailureIs503() {
        var q = new AccountDataExport(t -> {
            throw new IllegalStateException("db down");
        }, ds);
        assertEquals(503, q.export("tok-u1").status());
    }

    @Test
    void exportIsReadOnly() throws Exception {
        export.export("tok-u1");
        try (Connection c = ds.getConnection(); Statement s = c.createStatement();
             var rs = s.executeQuery("SELECT (SELECT COUNT(*) FROM mastery_attempt) + (SELECT COUNT(*) FROM analytics_event)"
                     + " + (SELECT COUNT(*) FROM progress_snapshot)")) {
            rs.next();
            assertEquals(6, rs.getInt(1));
        }
    }
}
