package jidoraku.lelexue.identity;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.mock.env.MockEnvironment;

import javax.sql.DataSource;
import java.time.Clock;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

/** S-74-e：保留期清理。保留期调到 1 天后过期数据被清掉；未配置的项不被误删。 */
@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
class RetentionServiceTest {

    @Autowired private Flyway flyway;
    @Autowired private DataSource dataSource;

    private JdbcTemplate jdbc;

    @BeforeEach
    void setUp() {
        flyway.clean();
        flyway.migrate();
        jdbc = new JdbcTemplate(dataSource);
        jdbc.update("INSERT INTO identity_login_audit (occurred_at, user_id, success, source_ip) "
                + "VALUES (TIMESTAMPADD(DAY, -3, CURRENT_TIMESTAMP(3)), 'u-old', TRUE, '1.1.1.1')");
        jdbc.update("INSERT INTO identity_login_audit (occurred_at, user_id, success, source_ip) "
                + "VALUES (CURRENT_TIMESTAMP(3), 'u-new', TRUE, '1.1.1.1')");
        jdbc.update("INSERT INTO identity_session (token_hash, user_id, kind, issued_at, expires_at) "
                + "VALUES (?, 'u-old', 'STUDENT', TIMESTAMPADD(DAY, -10, CURRENT_TIMESTAMP(3)), "
                + "TIMESTAMPADD(DAY, -3, CURRENT_TIMESTAMP(3)))", "a".repeat(64));
        jdbc.update("INSERT INTO identity_session (token_hash, user_id, kind, expires_at) "
                + "VALUES (?, 'u-new', 'STUDENT', TIMESTAMPADD(DAY, 3, CURRENT_TIMESTAMP(3)))", "b".repeat(64));
        insertFeedback("old-done", "done", -3);
        insertFeedback("old-new", "new", -3);
        insertFeedback("fresh-rejected", "rejected", 0);
    }

    private void insertFeedback(String key, String status, int reviewedDaysOffset) {
        jdbc.update("INSERT INTO identity_feedback (account_id, submitter_role, target_kind, subject, target_id, "
                + "kind, evidence_complete, category, status, reviewed_at) VALUES "
                + "(?, 'student', 'video', 'english', ?, 'correction', TRUE, 'content_error', ?, "
                + "TIMESTAMPADD(DAY, ?, CURRENT_TIMESTAMP(3)))", key, key, status, reviewedDaysOffset);
    }

    private RetentionService service(MockEnvironment env) {
        return new RetentionService(dataSource, env, Clock.systemUTC());
    }

    private int count(String table) {
        return jdbc.queryForObject("SELECT COUNT(*) FROM " + table, Integer.class);
    }

    @Test
    void unconfiguredItemsAreNeverDeleted() {
        Map<String, Integer> r = service(new MockEnvironment()).run();
        assertEquals(0, r.size());
        assertEquals(2, count("identity_login_audit"));
        assertEquals(2, count("identity_session"));
        assertEquals(3, count("identity_feedback"));
    }

    @Test
    void invalidValuesCountAsUnconfigured() {
        MockEnvironment env = new MockEnvironment()
                .withProperty(RetentionService.LOGIN_AUDIT_DAYS, "0")
                .withProperty(RetentionService.SESSION_DAYS, "abc")
                .withProperty(RetentionService.FEEDBACK_DAYS, "-5");
        assertEquals(0, service(env).run().size());
        assertEquals(2, count("identity_login_audit"));
        assertNull(RetentionService.parse(" "));
        assertEquals(7L, RetentionService.parse(" 7 "));
    }

    @Test
    void configuredOneDayRemovesExpiredOnly() {
        MockEnvironment env = new MockEnvironment()
                .withProperty(RetentionService.LOGIN_AUDIT_DAYS, "1")
                .withProperty(RetentionService.SESSION_DAYS, "1")
                .withProperty(RetentionService.FEEDBACK_DAYS, "1");
        Map<String, Integer> r = service(env).run();
        assertEquals(1, r.get("identity_login_audit"));
        assertEquals(1, r.get("identity_session"));
        assertEquals(1, r.get("identity_feedback"));
        assertEquals("u-new", jdbc.queryForObject("SELECT user_id FROM identity_login_audit", String.class));
        assertEquals("u-new", jdbc.queryForObject("SELECT user_id FROM identity_session", String.class));
        // 未处理（new）的反馈与未到期的已处理反馈不删。
        assertEquals(2, count("identity_feedback"));
    }

    @Test
    void onlyConfiguredItemIsCleaned() {
        MockEnvironment env = new MockEnvironment().withProperty(RetentionService.LOGIN_AUDIT_DAYS, "1");
        Map<String, Integer> r = service(env).run();
        assertEquals(1, r.size());
        assertEquals(2, count("identity_session"));
        assertEquals(3, count("identity_feedback"));
    }

    @Test
    void secondRunIsIdempotent() {
        MockEnvironment env = new MockEnvironment().withProperty(RetentionService.SESSION_DAYS, "1");
        service(env).run();
        assertEquals(0, service(env).run().get("identity_session"));
    }
}
