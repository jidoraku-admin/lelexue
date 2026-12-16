package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.sql.Connection;
import java.sql.ResultSet;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Map;
import java.util.Optional;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class MasteryProgressReceiverTest {

    private static final Clock CLOCK = Clock.fixed(Instant.parse("2026-12-16T10:00:00Z"), ZoneOffset.UTC);
    private static final Map<String, String> TOKENS = Map.of("tok-u1", "u1", "tok-u2", "u2");
    private static final SessionVerifier SESSIONS = t -> Optional.ofNullable(TOKENS.get(t));

    private DataSource ds;
    private MasteryEventReceiver mastery;
    private ProgressSyncReceiver progress;

    @BeforeEach
    void setUp() {
        ds = MysqlTestDatabase.reset();
        mastery = new MasteryEventReceiver(SESSIONS, new JdbcOutboxStore(ds), CLOCK);
        progress = new ProgressSyncReceiver(SESSIONS, ds, CLOCK);
    }

    private static String m(String user) {
        return "{\"userId\":\"" + user + "\",\"subject\":\"english\",\"knowledgePointId\":\"english.g3.v1.u01.k001\","
                + "\"level\":1,\"achievedAt\":\"2026-12-16T09:00:00Z\"}";
    }

    private static String p(String user) {
        return "{\"userId\":\"" + user + "\",\"unit\":\"U1\",\"progress\":{\"stars\":3}}";
    }

    private int count(String table) throws Exception {
        try (Connection c = ds.getConnection();
             ResultSet rs = c.createStatement().executeQuery("SELECT COUNT(*) FROM " + table)) {
            rs.next();
            return rs.getInt(1);
        }
    }

    @Test
    void masteryWritesOnce() throws Exception {
        assertEquals(ReceiveResult.ACCEPTED, mastery.receive("tok-u1", m("u1")));
        assertEquals(1, count("outbox_event"));
    }

    @Test
    void masteryRepeatReturnsSuccessWithoutSecondRow() throws Exception {
        mastery.receive("tok-u1", m("u1"));
        ReceiveResult again = mastery.receive("tok-u1", m("u1"));
        assertEquals(ReceiveResult.DUPLICATE, again);
        assertEquals(200, again.status);
        assertEquals(1, count("outbox_event"));
    }

    @Test
    void masteryMalformedIsRejected() throws Exception {
        assertEquals(ReceiveResult.REJECTED, mastery.receive("tok-u1", "not json"));
        assertEquals(ReceiveResult.REJECTED, mastery.receive("tok-u1", m("u1").replace("english.g3", "english.gx")));
        assertEquals(ReceiveResult.REJECTED, mastery.receive("tok-u1", m("u1").replace("\"level\":1", "\"level\":9")));
        assertEquals(ReceiveResult.REJECTED, mastery.receive("tok-u1", m("u1").replace("2026-12-16T09:00:00Z", "yesterday")));
        assertEquals(0, count("outbox_event"));
    }

    @Test
    void masteryIdentityMismatchAndBadTokenAreRefused() throws Exception {
        assertEquals(ReceiveResult.FORBIDDEN, mastery.receive("tok-u2", m("u1")));
        assertEquals(ReceiveResult.UNAUTHORIZED, mastery.receive("bad", m("u1")));
        assertEquals(ReceiveResult.UNAUTHORIZED, mastery.receive(null, m("u1")));
        assertEquals(0, count("outbox_event"));
    }

    @Test
    void progressWritesAndRepeatOverwritesSameRow() throws Exception {
        assertEquals(ReceiveResult.ACCEPTED, progress.receive("tok-u1", p("u1")));
        assertEquals(ReceiveResult.ACCEPTED, progress.receive("tok-u1", p("u1").replace("3", "5")));
        assertEquals(1, count("progress_snapshot"));
        try (Connection c = ds.getConnection();
             ResultSet rs = c.createStatement().executeQuery("SELECT progress_json FROM progress_snapshot")) {
            rs.next();
            assertEquals("{\"stars\":5}", rs.getString(1));
        }
    }

    @Test
    void progressMalformedAndIdentityMismatch() throws Exception {
        assertEquals(ReceiveResult.REJECTED, progress.receive("tok-u1", "{\"userId\":\"u1\",\"unit\":\"U1\"}"));
        assertEquals(ReceiveResult.REJECTED, progress.receive("tok-u1", "[]"));
        assertEquals(ReceiveResult.FORBIDDEN, progress.receive("tok-u2", p("u1")));
        assertEquals(ReceiveResult.UNAUTHORIZED, progress.receive("", p("u1")));
        assertEquals(0, count("progress_snapshot"));
    }

    @Test
    void verifierFailureIsRetryableNotAuthorized() {
        var r = new ProgressSyncReceiver(t -> {
            throw new IllegalStateException("db down");
        }, ds, CLOCK);
        assertEquals(ReceiveResult.RETRY, r.receive("tok-u1", p("u1")));
    }
}
