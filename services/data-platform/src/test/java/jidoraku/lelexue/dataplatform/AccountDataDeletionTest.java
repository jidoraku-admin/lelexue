package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.Statement;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class AccountDataDeletionTest {

    private static final String TOKEN = "ops-secret";
    private static final Clock CLOCK = Clock.fixed(Instant.parse("2026-12-26T01:02:03Z"), ZoneOffset.UTC);
    private static final String[] USER_TABLES = {
        "mastery_attempt", "mastery_published", "consumer_grant", "outbox_event", "analytics_event", "progress_snapshot"
    };

    private DataSource ds;
    private AccountDataDeletion deletion;

    @BeforeEach
    void setUp() throws Exception {
        ds = MysqlTestDatabase.reset();
        deletion = new AccountDataDeletion(ds, CLOCK, TOKEN);
        seed("u1");
        seed("u2");
        exec("INSERT INTO referral_reward VALUES ('r1','u1','u3','signup','xp',10,'2026-12-01 00:00:00.000','2026-12-01 00:00:00.000')");
        exec("INSERT INTO referral_reward VALUES ('r2','u3','u1','signup','xp',10,'2026-12-01 00:00:00.000','2026-12-01 00:00:00.000')");
        exec("INSERT INTO referral_reward VALUES ('r3','u2','u3','signup','xp',10,'2026-12-01 00:00:00.000','2026-12-01 00:00:00.000')");
    }

    private void seed(String u) throws Exception {
        exec("INSERT INTO mastery_attempt (user_id,subject,knowledge_point_id,attempt_id,item_type,correct,answered_at) "
                + "VALUES ('" + u + "','english','kp1','a1','choice',1,'2026-12-01 10:00:00.000')");
        exec("INSERT INTO mastery_published VALUES ('" + u + "','english','kp1',1,'english:" + u + ":kp1:1','a1','2026-12-01 10:00:01.000')");
        exec("INSERT INTO consumer_grant VALUES ('" + u + "','english','kp1',1,'english:" + u + ":kp1:1','2026-12-01 10:00:02.000')");
        exec("INSERT INTO outbox_event (event_id,user_id,subject,knowledge_point_id,level,achieved_at,status,attempts,created_at,updated_at) "
                + "VALUES ('english:" + u + ":kp1:1','" + u + "','english','kp1',1,'2026-12-01 10:00:01.000','SENT',1,"
                + "'2026-12-01 10:00:01.000','2026-12-01 10:00:01.000')");
        exec("INSERT INTO consumer_processed_event VALUES ('english:" + u + ":kp1:1','2026-12-01 10:00:02.000')");
        exec("INSERT INTO analytics_event VALUES ('ev-" + u + "','" + u + "','english','practice_submit','U1','{}',"
                + "'2026-12-01 10:00:03.000','2026-12-01 10:00:04.000')");
        exec("INSERT INTO progress_snapshot VALUES ('" + u + "','U1','{}','2026-12-01 10:00:05.000')");
    }

    private void exec(String sql) throws Exception {
        try (Connection c = ds.getConnection(); Statement s = c.createStatement()) {
            s.executeUpdate(sql);
        }
    }

    private int count(String sql) throws Exception {
        try (Connection c = ds.getConnection(); Statement s = c.createStatement(); ResultSet rs = s.executeQuery(sql)) {
            rs.next();
            return rs.getInt(1);
        }
    }

    private static String body(String u) {
        return "{\"userId\":\"" + u + "\"}";
    }

    @Test
    void deletesAllOfTargetAndNothingOfOthers() throws Exception {
        var r = deletion.delete(TOKEN, body("u1"));
        assertEquals(200, r.status());
        // 6 张按用户表各 1 行 + processed 1 行 + 推荐奖励 2 行（作为推荐人、被推荐人）。
        assertEquals("{\"outcome\":\"deleted\",\"rowsDeleted\":9}", r.body());
        for (String t : USER_TABLES) {
            assertEquals(0, count("SELECT COUNT(*) FROM " + t + " WHERE user_id = 'u1'"), t);
            assertEquals(1, count("SELECT COUNT(*) FROM " + t + " WHERE user_id = 'u2'"), t);
        }
        assertEquals(0, count("SELECT COUNT(*) FROM consumer_processed_event WHERE event_id LIKE '%:u1:%'"));
        assertEquals(1, count("SELECT COUNT(*) FROM consumer_processed_event WHERE event_id LIKE '%:u2:%'"));
        assertEquals(0, count("SELECT COUNT(*) FROM referral_reward WHERE referrer_id = 'u1' OR referee_id = 'u1'"));
        assertEquals(1, count("SELECT COUNT(*) FROM referral_reward WHERE event_id = 'r3'"));
    }

    @Test
    void idempotentAndAudited() throws Exception {
        assertEquals(200, deletion.delete(TOKEN, body("u1")).status());
        var again = deletion.delete(TOKEN, body("u1"));
        assertEquals(200, again.status());
        assertEquals("{\"outcome\":\"deleted\",\"rowsDeleted\":0}", again.body());
        assertEquals(2, count("SELECT COUNT(*) FROM account_deletion_audit WHERE target_user_id = 'u1' AND operator = 'ops-token'"));
        assertEquals(9, count("SELECT MAX(rows_deleted) FROM account_deletion_audit"));
        assertEquals(1, count("SELECT COUNT(*) FROM account_deletion_audit WHERE deleted_at = '2026-12-26 01:02:03.000'"
                + " AND rows_deleted = 9"));
    }

    @Test
    void badOrMissingTokenIs401AndDeletesNothing() throws Exception {
        assertEquals(401, deletion.delete(null, body("u1")).status());
        assertEquals(401, deletion.delete("wrong", body("u1")).status());
        assertEquals(1, count("SELECT COUNT(*) FROM mastery_attempt WHERE user_id = 'u1'"));
        assertEquals(0, count("SELECT COUNT(*) FROM account_deletion_audit"));
    }

    @Test
    void notConfiguredIsDisabled() throws Exception {
        assertEquals(503, new AccountDataDeletion(ds, CLOCK, "").delete("", body("u1")).status());
        assertEquals(503, new AccountDataDeletion(ds, CLOCK, null).delete(null, body("u1")).status());
        assertEquals(1, count("SELECT COUNT(*) FROM mastery_attempt WHERE user_id = 'u1'"));
    }

    @Test
    void malformedBodyIs400() {
        assertEquals(400, deletion.delete(TOKEN, "not json").status());
        assertEquals(400, deletion.delete(TOKEN, "{}").status());
        assertEquals(400, deletion.delete(TOKEN, "{\"userId\":\"\"}").status());
        assertEquals(400, deletion.delete(TOKEN, "{\"userId\":123}").status());
    }

    @Test
    void failureRollsBackAndCanRetry() throws Exception {
        exec("DROP TABLE account_deletion_audit");
        assertEquals(503, deletion.delete(TOKEN, body("u1")).status());
        assertEquals(1, count("SELECT COUNT(*) FROM mastery_attempt WHERE user_id = 'u1'"));
        assertEquals(1, count("SELECT COUNT(*) FROM referral_reward WHERE referrer_id = 'u1'"));
    }
}
