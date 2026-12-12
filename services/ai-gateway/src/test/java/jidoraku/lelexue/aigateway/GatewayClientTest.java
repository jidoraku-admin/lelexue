package jidoraku.lelexue.aigateway;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertFalse;

import java.net.InetSocketAddress;
import java.net.URI;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class GatewayClientTest {
    private GatewayHttpServer server;
    private URI base;

    @BeforeEach
    void start() throws Exception {
        Clock clock = Clock.fixed(Instant.parse("2026-12-12T00:00:00Z"), ZoneOffset.UTC);
        var auth = new ServiceTokenAuthenticator(
            List.of(new ServiceTokenAuthenticator.ServiceToken("english", "tok-en", null)), clock);
        var gw = new AiGateway(StudentDataDetector.withDefaults(), new RateLimiter(100, 60_000, clock),
            new ModelBackend() {
                public String complete(GatewayRequest r) { return "生成文本"; }
                public List<List<Double>> embed(GatewayRequest r) { return List.of(List.of(0.5, 0.25)); }
            }, null, new ArrayList<AuditLog.Entry>()::add, clock);
        var idx = new InMemoryContentIndex();
        idx.add("english", "a", "apple", Map.of("unit", "1"), List.of(0.5, 0.25));
        gw.withIndex(idx);
        server = new GatewayHttpServer(gw, auth, new InetSocketAddress("127.0.0.1", 0));
        server.start();
        base = URI.create("http://127.0.0.1:" + server.port());
    }

    @AfterEach
    void stop() { server.stop(); }

    private GatewayClient client(String token) { return new GatewayClient(base, token, Duration.ofSeconds(5)); }

    private static GatewayRequest req(Purpose p, String userId, List<String> fields) {
        return new GatewayRequest("english", p, userId, fields, List.of(), Map.of());
    }

    @Test
    void completeOk() {
        var r = client("tok-en").complete(req(Purpose.ITEM_GEN, null, List.of("unit")));
        assertEquals(Status.OK, r.status());
        assertEquals(Route.CLOUD, r.route());
        assertEquals("生成文本", r.text());
    }

    @Test
    void studentDataRejected() {
        var r = client("tok-en").complete(req(Purpose.ITEM_GEN, "u1", List.of("unit")));
        assertEquals(Status.REJECTED, r.status());
        assertNull(r.text());
    }

    @Test
    void embedAndRetrieve() {
        var e = client("tok-en").embed(req(Purpose.EMBED_CONTENT, null, List.of("unit")));
        assertEquals(Status.OK, e.status());
        assertEquals(List.of(List.of(0.5, 0.25)), e.vectors());
        var r = client("tok-en").retrieve("english", "apple", Map.of("unit", "1"), 3);
        assertEquals(Status.OK, r.status());
        assertEquals(1, r.chunks().size());
        assertEquals("apple", r.chunks().get(0).text());
        assertEquals("1", r.chunks().get(0).meta().get("unit"));
    }

    @Test
    void badTokenThrowsWithoutLeakingToken() {
        var ex = assertThrows(GatewayClient.GatewayClientException.class,
            () -> client("wrong-token").complete(req(Purpose.ITEM_GEN, null, List.of())));
        assertEquals(401, ex.httpStatus());
        assertFalse(ex.getMessage().contains("wrong-token"));
    }

    @Test
    void unreachableGatewayThrows() {
        server.stop();
        var ex = assertThrows(GatewayClient.GatewayClientException.class,
            () -> client("tok-en").complete(req(Purpose.ITEM_GEN, null, List.of())));
        assertEquals(-1, ex.httpStatus());
    }
}
