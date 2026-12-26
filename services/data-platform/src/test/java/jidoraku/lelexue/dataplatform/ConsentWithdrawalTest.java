package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.Statement;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Map;
import java.util.Optional;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

/** D-34：撤回 personal-info 后，答题（掌握度、进度）与埋点写入被拒绝并返回明确错误码；重新授权后恢复。 */
class ConsentWithdrawalTest {

    private static final Clock CLOCK = Clock.fixed(Instant.parse("2026-12-26T10:00:00Z"), ZoneOffset.UTC);
    private static final Map<String, String> TOKENS = Map.of("tok-u1", "u1", "tok-u2", "u2");
    private static final SessionVerifier SESSIONS = t -> Optional.ofNullable(TOKENS.get(t));

    private DataSource ds;
    private MasteryEventReceiver mastery;
    private ProgressSyncReceiver progress;
    private AnalyticsReceiver analytics;

    @BeforeEach
    void setUp() throws Exception {
        ds = MysqlTestDatabase.reset();
        try (Connection c = ds.getConnection(); Statement s = c.createStatement()) {
            // 与 services/identity V7__guardian_consent.sql 同结构（去掉外键；测试库里没有身份服务的迁移）
            s.execute("CREATE TABLE IF NOT EXISTS identity_guardian_consent (id BIGINT AUTO_INCREMENT PRIMARY KEY, "
                    + "occurred_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3), parent_id VARCHAR(64) NOT NULL, "
                    + "student_id VARCHAR(64) NOT NULL, purpose VARCHAR(32) NOT NULL, granted BOOLEAN NOT NULL)");
            s.execute("DELETE FROM identity_guardian_consent");
        }
        ConsentGate gate = new JdbcConsentGate(ds);
        mastery = new MasteryEventReceiver(SESSIONS, new JdbcOutboxStore(ds), CLOCK);
        mastery.withConsent(gate);
        progress = new ProgressSyncReceiver(SESSIONS, ds, CLOCK);
        progress.withConsent(gate);
        analytics = new AnalyticsReceiver(new JdbcAnalyticsIngest(ds, CLOCK)).withConsent(gate);
    }

    private void consent(String student, String purpose, boolean granted) throws Exception {
        try (Connection c = ds.getConnection(); Statement s = c.createStatement()) {
            s.execute("INSERT INTO identity_guardian_consent (parent_id, student_id, purpose, granted) VALUES ('p1','"
                    + student + "','" + purpose + "'," + granted + ")");
        }
    }

    private static String m(String user) {
        return "{\"userId\":\"" + user + "\",\"subject\":\"english\",\"knowledgePointId\":\"english.g3.v1.u01.k001\","
                + "\"level\":1,\"achievedAt\":\"2026-12-26T09:00:00Z\"}";
    }

    private static String p(String user) {
        return "{\"userId\":\"" + user + "\",\"unit\":\"U1\",\"progress\":{\"stars\":3}}";
    }

    private static String a(String id, String user) {
        return "{\"eventId\":\"" + id + "\",\"userId\":\"" + user + "\",\"subject\":\"english\","
                + "\"type\":\"diagnostic_complete\",\"occurredAt\":\"2026-12-26T09:59:00.000Z\",\"props\":{}}";
    }

    private int count(String table) throws Exception {
        try (Connection c = ds.getConnection();
             ResultSet rs = c.createStatement().executeQuery("SELECT COUNT(*) FROM " + table)) {
            rs.next();
            return rs.getInt(1);
        }
    }

    @Test
    void withdrawnStudentWritesAreRejectedWithClearCode() throws Exception {
        consent("u1", "personal-info", true);
        consent("u1", "personal-info", false);
        assertEquals(ReceiveResult.CONSENT_WITHDRAWN, mastery.receive("tok-u1", m("u1")));
        assertEquals(ReceiveResult.CONSENT_WITHDRAWN, progress.receive("tok-u1", p("u1")));
        assertEquals(AnalyticsReceiver.Outcome.CONSENT_WITHDRAWN, analytics.receive(a("e1", "u1")));
        assertEquals("consent_withdrawn", ReceiveResult.CONSENT_WITHDRAWN.label);
        assertEquals(403, ReceiveResult.CONSENT_WITHDRAWN.status);
        assertEquals(403, AnalyticsReceiver.Outcome.CONSENT_WITHDRAWN.status);
        assertEquals(0, count("outbox_event"));
        assertEquals(0, count("progress_snapshot"));
        assertEquals(0, count("analytics_event"));
    }

    @Test
    void otherStudentsAndOtherPurposesUnaffected() throws Exception {
        consent("u1", "personal-info", false);
        consent("u2", "push", false);
        assertEquals(ReceiveResult.ACCEPTED, mastery.receive("tok-u2", m("u2")));
        assertEquals(AnalyticsReceiver.Outcome.ACCEPTED, analytics.receive(a("e2", "u2")));
    }

    @Test
    void neverRecordedIsNotTreatedAsWithdrawn() {
        assertEquals(ReceiveResult.ACCEPTED, progress.receive("tok-u1", p("u1")));
    }

    @Test
    void regrantRestoresWrites() throws Exception {
        consent("u1", "personal-info", false);
        assertEquals(ReceiveResult.CONSENT_WITHDRAWN, mastery.receive("tok-u1", m("u1")));
        consent("u1", "personal-info", true);
        assertEquals(ReceiveResult.ACCEPTED, mastery.receive("tok-u1", m("u1")));
    }

    @Test
    void lookupFailureAsksClientToRetryInsteadOfAllowing() {
        ProgressSyncReceiver r = new ProgressSyncReceiver(SESSIONS, ds, CLOCK);
        r.withConsent(id -> { throw new IllegalStateException("db down"); });
        assertEquals(ReceiveResult.RETRY, r.receive("tok-u1", p("u1")));
    }
}
