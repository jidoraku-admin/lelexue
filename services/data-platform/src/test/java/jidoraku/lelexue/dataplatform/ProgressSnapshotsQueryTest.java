package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import com.fasterxml.jackson.databind.JsonNode;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Map;
import java.util.Optional;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class ProgressSnapshotsQueryTest {

    private static final Clock CLOCK = Clock.fixed(Instant.parse("2026-12-17T10:00:00Z"), ZoneOffset.UTC);
    private static final Map<String, String> TOKENS = Map.of("tok-u1", "u1", "tok-u2", "u2", "tok-u3", "u3");
    private static final SessionVerifier SESSIONS = t -> Optional.ofNullable(TOKENS.get(t));

    private DataSource ds;
    private ProgressSyncReceiver sync;
    private ProgressSnapshotsQuery query;

    @BeforeEach
    void setUp() {
        ds = MysqlTestDatabase.reset();
        sync = new ProgressSyncReceiver(SESSIONS, ds, CLOCK);
        query = new ProgressSnapshotsQuery(SESSIONS, ds);
    }

    private static String p(String user, String unit, int stars) {
        return "{\"userId\":\"" + user + "\",\"unit\":\"" + unit + "\",\"progress\":{\"stars\":" + stars + "}}";
    }

    private static JsonNode json(String s) throws Exception {
        return AuthedJsonReceiver.MAPPER.readTree(s);
    }

    @Test
    void ownerGetsOwnSnapshots() throws Exception {
        sync.receive("tok-u1", p("u1", "U1", 3));
        sync.receive("tok-u1", p("u1", "U2", 2));
        var r = query.fetch("tok-u1");
        assertEquals(200, r.status());
        JsonNode a = json(r.body());
        assertEquals(2, a.size());
        assertEquals("U1", a.get(0).get("unit").asText());
        assertEquals(3, a.get(0).get("progress").get("stars").asInt());
        assertEquals("2026-12-17T10:00:00Z", a.get(0).get("updatedAt").asText());
        assertEquals("U2", a.get(1).get("unit").asText());
    }

    @Test
    void missingOrBadTokenIs401() {
        assertEquals(401, query.fetch(null).status());
        assertEquals(401, query.fetch("").status());
        assertEquals(401, query.fetch("expired").status());
    }

    @Test
    void onlyOwnDataIsReturned() throws Exception {
        sync.receive("tok-u1", p("u1", "U1", 3));
        sync.receive("tok-u2", p("u2", "U1", 1));
        JsonNode a = json(query.fetch("tok-u2").body());
        assertEquals(1, a.size());
        assertEquals(1, a.get(0).get("progress").get("stars").asInt());
    }

    @Test
    void emptyResultIsEmptyArray() {
        var r = query.fetch("tok-u3");
        assertEquals(200, r.status());
        assertEquals("[]", r.body());
    }

    @Test
    void verifierFailureIs503() {
        var q = new ProgressSnapshotsQuery(t -> {
            throw new IllegalStateException("db down");
        }, ds);
        assertEquals(503, q.fetch("tok-u1").status());
    }
}
