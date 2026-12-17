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

class ProgressSnapshotsReaderTest {

    private static final Clock CLOCK = Clock.fixed(Instant.parse("2026-12-17T10:00:00Z"), ZoneOffset.UTC);
    private static final Map<String, String> TOKENS = Map.of("tok-u1", "u1", "tok-u2", "u2");
    private static final SessionVerifier SESSIONS = t -> Optional.ofNullable(TOKENS.get(t));

    private ProgressSyncReceiver writer;
    private ProgressSnapshotsReader reader;

    @BeforeEach
    void setUp() {
        DataSource ds = MysqlTestDatabase.reset();
        writer = new ProgressSyncReceiver(SESSIONS, ds, CLOCK);
        reader = new ProgressSnapshotsReader(SESSIONS, ds);
    }

    private void put(String token, String user, String unit, int stars) {
        assertEquals(ReceiveResult.ACCEPTED, writer.receive(token,
                "{\"userId\":\"" + user + "\",\"unit\":\"" + unit + "\",\"progress\":{\"stars\":" + stars + "}}"));
    }

    @Test
    void returnsOwnSnapshots() throws Exception {
        put("tok-u1", "u1", "U1", 3);
        put("tok-u1", "u1", "V2", 5);
        var r = reader.read("tok-u1");
        assertEquals(200, r.status());
        JsonNode a = AuthedJsonReceiver.MAPPER.readTree(r.body());
        assertEquals(2, a.size());
        assertEquals("U1", a.get(0).get("unit").asText());
        assertEquals(3, a.get(0).get("progress").get("stars").asInt());
        assertEquals("2026-12-17T10:00:00Z", a.get(0).get("updatedAt").asText());
        assertEquals("V2", a.get(1).get("unit").asText());
    }

    @Test
    void onlyReturnsOwnerNotOthers() throws Exception {
        put("tok-u1", "u1", "U1", 3);
        put("tok-u2", "u2", "U1", 9);
        JsonNode a = AuthedJsonReceiver.MAPPER.readTree(reader.read("tok-u2").body());
        assertEquals(1, a.size());
        assertEquals(9, a.get(0).get("progress").get("stars").asInt());
    }

    @Test
    void emptyResultIsEmptyArray() {
        var r = reader.read("tok-u1");
        assertEquals(200, r.status());
        assertEquals("[]", r.body());
    }

    @Test
    void missingOrInvalidTokenIs401() {
        put("tok-u1", "u1", "U1", 3);
        assertEquals(401, reader.read(null).status());
        assertEquals(401, reader.read("").status());
        assertEquals(401, reader.read("bad").status());
        assertFalse(reader.read("bad").body().contains("stars"));
    }

    @Test
    void verifierFailureIsRetryable() {
        var r = new ProgressSnapshotsReader(t -> {
            throw new IllegalStateException("db down");
        }, MysqlTestDatabase.reset());
        assertEquals(503, r.read("tok-u1").status());
    }
}
