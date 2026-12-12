package jidoraku.lelexue.aigateway;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;

/** S-25-d：路由、限流、审计与私有边界的端到端测试（只用合成数据）。 */
class GatewayBoundaryTest {
    private static final String SECRET = "SYNTH-SECRET-9f3a";

    private final List<AuditLog.Entry> log = new ArrayList<>();
    private final List<String> cloudSeen = new ArrayList<>();
    private final List<String> privateSeen = new ArrayList<>();
    private Instant now = Instant.parse("2026-12-12T00:00:00Z");
    private final Clock clock = new Clock() {
        public ZoneId getZone() { return ZoneOffset.UTC; }
        public Clock withZone(ZoneId z) { return this; }
        public Instant instant() { return now; }
    };

    private AiGateway gw(int limit, boolean withPrivate) {
        ModelBackend cloud = r -> { cloudSeen.add(r.subject()); return "cloud"; };
        ModelBackend priv = withPrivate ? r -> { privateSeen.add(r.subject()); return "private"; } : null;
        return new AiGateway(StudentDataDetector.withDefaults(), new RateLimiter(limit, 60_000, clock),
            cloud, priv, log::add, clock);
    }

    private GatewayRequest req(String subject, Purpose p, String userId, List<String> fields, List<String> texts) {
        return new GatewayRequest(subject, p, userId, fields, texts, Map.of());
    }

    @Test
    void studentDataRoutesToPrivateAndNeverToCloud() {
        var g = gw(10, true);
        var r1 = g.complete(req("math", Purpose.ITEM_GEN, null, List.of("answers"), List.of()));
        var r2 = g.complete(req("math", Purpose.HINT, null, List.of(), List.of()));
        var r3 = g.complete(req("math", Purpose.ITEM_GEN, null, List.of(), List.of("手机 13812345678")));
        for (var r : List.of(r1, r2, r3)) {
            assertEquals(Status.OK, r.status());
            assertEquals(Route.PRIVATE, r.route());
        }
        assertTrue(cloudSeen.isEmpty());
        assertEquals(3, privateSeen.size());
    }

    @Test
    void studentDataWithoutPrivateBackendIsNotAvailableAndCloudUntouched() {
        var g = gw(10, false);
        for (var p : Purpose.values()) {
            g.complete(req("physics", p, null, List.of("studentName"), List.of()));
        }
        assertTrue(cloudSeen.isEmpty());
        assertTrue(log.stream().allMatch(e -> e.route() != Route.CLOUD));
    }

    @Test
    void embedWithStudentDataNeverCallsAnyBackend() {
        var g = gw(10, true);
        var r = g.embed(req("chinese", Purpose.EMBED_CONTENT, null, List.of("score"), List.of("x")));
        assertEquals(Status.REJECTED, r.status());
        assertTrue(cloudSeen.isEmpty());
        assertTrue(privateSeen.isEmpty());
    }

    @Test
    void rateLimitIsPerSubjectAndPurposeAndResetsAfterWindow() {
        var g = gw(2, false);
        assertEquals(Status.OK, g.complete(req("english", Purpose.ITEM_GEN, null, List.of(), List.of())).status());
        assertEquals(Status.OK, g.complete(req("english", Purpose.ITEM_GEN, null, List.of(), List.of())).status());
        assertEquals(Status.RATE_LIMITED, g.complete(req("english", Purpose.ITEM_GEN, null, List.of(), List.of())).status());
        // 其他学科、其他用途不受影响
        assertEquals(Status.OK, g.complete(req("math", Purpose.ITEM_GEN, null, List.of(), List.of())).status());
        assertEquals(Status.OK, g.complete(req("english", Purpose.ASSET_TEXT, null, List.of(), List.of())).status());
        now = now.plus(Duration.ofSeconds(61));
        assertEquals(Status.OK, g.complete(req("english", Purpose.ITEM_GEN, null, List.of(), List.of())).status());
    }

    @Test
    void rateLimitAlsoAppliesToPrivateRoute() {
        var g = gw(1, true);
        assertEquals(Status.OK, g.complete(req("math", Purpose.HINT, null, List.of(), List.of())).status());
        var r = g.complete(req("math", Purpose.HINT, null, List.of(), List.of()));
        assertEquals(Status.RATE_LIMITED, r.status());
        assertEquals(Route.PRIVATE, r.route());
        assertEquals(1, privateSeen.size());
    }

    @Test
    void everyPathIsAuditedWithoutFieldValues() {
        var g = gw(1, true);
        g.complete(new GatewayRequest("math", Purpose.ITEM_GEN, null, List.of("stem"), List.of(SECRET),
            Map.of("answer", SECRET)));
        g.complete(new GatewayRequest("math", Purpose.ITEM_GEN, null, List.of("stem"), List.of(SECRET), Map.of()));
        g.complete(new GatewayRequest("math", Purpose.ITEM_GEN, "u-" + SECRET, List.of(), List.of(SECRET), Map.of()));
        g.embed(new GatewayRequest("math", Purpose.HINT, null, List.of(), List.of(SECRET), Map.of()));
        assertEquals(4, log.size());
        for (var e : log) {
            assertFalse(e.toString().contains(SECRET), e.toString());
        }
        assertEquals(Route.PRIVATE, log.get(0).route());
        assertEquals(Status.RATE_LIMITED, log.get(1).status());
        assertEquals(Status.REJECTED, log.get(2).status());
        assertEquals(Status.REJECTED, log.get(3).status());
    }

    @Test
    void detectorFailureIsAuditedAsRejectedWithoutBackendCall() {
        var bad = new StudentDataDetector(List.of()) {
            @Override public List<String> detect(GatewayRequest r) { throw new IllegalStateException(SECRET); }
        };
        var g = new AiGateway(bad, new RateLimiter(5, 60_000, clock), r -> { cloudSeen.add("x"); return "c"; },
            r -> { privateSeen.add("x"); return "p"; }, log::add, clock);
        var r = g.complete(req("math", Purpose.ITEM_GEN, null, List.of(), List.of()));
        assertEquals(Status.REJECTED, r.status());
        assertTrue(cloudSeen.isEmpty() && privateSeen.isEmpty());
        assertEquals(List.of("detector-error"), log.get(0).hitFieldNames());
        assertFalse(log.get(0).toString().contains(SECRET));
    }
}
