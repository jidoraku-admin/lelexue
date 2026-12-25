package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.Statement;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class DataRetentionJobTest {

    private static final Clock CLOCK = Clock.fixed(Instant.parse("2026-12-26T00:00:00Z"), ZoneOffset.UTC);
    private static final String OLD = "2026-12-20 00:00:00.000"; // 6 天前
    private static final String NEW = "2026-12-25 12:00:00.000"; // 12 小时前

    private DataSource ds;
    private final Map<String, String> env = new HashMap<>();
    private final List<String> warnings = new ArrayList<>();

    @BeforeEach
    void setUp() throws Exception {
        ds = MysqlTestDatabase.reset();
        seed("old", OLD);
        seed("new", NEW);
    }

    private void seed(String u, String t) throws Exception {
        exec("INSERT INTO mastery_attempt (user_id,subject,knowledge_point_id,attempt_id,item_type,correct,answered_at) "
                + "VALUES ('" + u + "','english','kp1','a-" + u + "','choice',1,'" + t + "')");
        exec("INSERT INTO mastery_published VALUES ('" + u + "','english','kp1',1,'e-" + u + "','a-" + u + "','" + t + "')");
        exec("INSERT INTO consumer_grant VALUES ('" + u + "','english','kp1',1,'e-" + u + "','" + t + "')");
        exec("INSERT INTO analytics_event VALUES ('ev-" + u + "','" + u + "','english','practice_submit','U1','{}','" + t + "','" + t + "')");
        exec("INSERT INTO progress_snapshot VALUES ('" + u + "','U1','{}','" + t + "')");
        exec("INSERT INTO referral_reward VALUES ('r-" + u + "','" + u + "','x','signup','xp',10,'" + t + "','" + t + "')");
    }

    private void exec(String sql) throws Exception {
        try (Connection c = ds.getConnection(); Statement s = c.createStatement()) {
            s.executeUpdate(sql);
        }
    }

    private int count(String table) throws Exception {
        try (Connection c = ds.getConnection(); Statement s = c.createStatement();
                ResultSet rs = s.executeQuery("SELECT COUNT(*) FROM " + table)) {
            rs.next();
            return rs.getInt(1);
        }
    }

    private DataRetentionJob job() {
        return new DataRetentionJob(ds, CLOCK, env::get, warnings::add);
    }

    @Test
    void nothingConfiguredDeletesNothingAndWarnsPerTable() throws Exception {
        assertTrue(job().runOnce().isEmpty());
        for (String t : DataRetentionJob.TABLES.keySet()) assertEquals(2, count(t), t);
        assertEquals(DataRetentionJob.TABLES.size(), warnings.size());
    }

    @Test
    void oneDayRetentionRemovesOldKeepsNew() throws Exception {
        for (String t : DataRetentionJob.TABLES.keySet()) env.put(DataRetentionJob.envKey(t), "1");
        var r = job().runOnce();
        for (String t : DataRetentionJob.TABLES.keySet()) {
            assertEquals(1, r.get(t), t);
            assertEquals(1, count(t), t);
        }
        assertTrue(warnings.isEmpty());
        assertEquals(0, job().runOnce().values().stream().mapToInt(Integer::intValue).sum()); // 幂等
    }

    @Test
    void onlyConfiguredTableIsTouched() throws Exception {
        env.put("LELEXUE_RETENTION_ANALYTICS_EVENT_DAYS", "1");
        var r = job().runOnce();
        assertEquals(Map.of("analytics_event", 1), r);
        assertEquals(1, count("analytics_event"));
        assertEquals(2, count("mastery_attempt"));
        assertEquals(2, count("progress_snapshot"));
    }

    @Test
    void invalidValuesAreNotDeletedAndWarn() throws Exception {
        env.put("LELEXUE_RETENTION_MASTERY_ATTEMPT_DAYS", "abc");
        env.put("LELEXUE_RETENTION_PROGRESS_SNAPSHOT_DAYS", "0");
        env.put("LELEXUE_RETENTION_REFERRAL_REWARD_DAYS", "-3");
        assertTrue(job().runOnce().isEmpty());
        assertEquals(2, count("mastery_attempt"));
        assertEquals(2, count("progress_snapshot"));
        assertEquals(2, count("referral_reward"));
        assertTrue(warnings.stream().anyMatch(w -> w.contains("MASTERY_ATTEMPT") && w.contains("非法")));
    }

    @Test
    void longRetentionKeepsEverything() throws Exception {
        for (String t : DataRetentionJob.TABLES.keySet()) env.put(DataRetentionJob.envKey(t), "30");
        job().runOnce().values().forEach(n -> assertEquals(0, n));
        for (String t : DataRetentionJob.TABLES.keySet()) assertEquals(2, count(t), t);
    }
}
