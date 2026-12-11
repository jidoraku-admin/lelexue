package jidoraku.lelexue.aigateway;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;

class AiGatewayTest {
    private final List<AuditLog.Entry> log = new ArrayList<>();
    private final int[] cloudCalls = {0};
    private boolean cloudDown = false;

    private AiGateway gw(int limit) {
        Clock clock = Clock.fixed(Instant.parse("2026-12-11T00:00:00Z"), ZoneOffset.UTC);
        ModelBackend cloud = r -> {
            cloudCalls[0]++;
            if (cloudDown) {
                throw new ModelBackend.BackendUnavailableException("down");
            }
            return "ok";
        };
        return new AiGateway(StudentDataDetector.withDefaults(), new RateLimiter(limit, 60_000, clock),
            cloud, null, log::add, clock);
    }

    private GatewayRequest req(Purpose p, String userId, List<String> fields, List<String> texts) {
        return new GatewayRequest("english", p, userId, fields, texts, Map.of());
    }

    @Test
    void cleanOfflineRequestGoesToCloud() {
        var r = gw(5).complete(req(Purpose.ITEM_GEN, null, List.of("stem", "options"), List.of("apple 的中文意思")));
        assertEquals(Status.OK, r.status());
        assertEquals(Route.CLOUD, r.route());
    }

    @Test
    void forbiddenFieldNameNeverReachesCloud() {
        var r = gw(5).complete(req(Purpose.ITEM_GEN, null, List.of("stem", "answers", "mistakeIds"), List.of()));
        assertEquals(0, cloudCalls[0]);
        assertEquals(Status.NOT_AVAILABLE, r.status());
        assertTrue(r.rejectedFields().containsAll(List.of("answers", "mistakeIds")));
    }

    @Test
    void userIdOnOfflinePurposeIsRejected() {
        var r = gw(5).complete(req(Purpose.ASSET_TEXT, "u1", List.of(), List.of()));
        assertEquals(Status.REJECTED, r.status());
        assertEquals(0, cloudCalls[0]);
    }

    @Test
    void studentPurposeNotAvailableInPhase1() {
        var r = gw(5).complete(req(Purpose.HINT, null, List.of(), List.of()));
        assertEquals(Status.NOT_AVAILABLE, r.status());
        assertEquals(0, cloudCalls[0]);
    }

    @Test
    void textPatternFallback() {
        var r = gw(5).complete(req(Purpose.ITEM_GEN, null, List.of(), List.of("联系 13812345678")));
        assertEquals(0, cloudCalls[0]);
        assertTrue(r.rejectedFields().contains("text:phone"));
    }

    @Test
    void variableKeysAreScanned() {
        var rq = new GatewayRequest("math", Purpose.ITEM_GEN, null, List.of(), List.of(), Map.of("studentName", "x"));
        assertEquals(Status.NOT_AVAILABLE, gw(5).complete(rq).status());
    }

    @Test
    void detectorErrorMeansReject() {
        Clock clock = Clock.systemUTC();
        var detector = new StudentDataDetector(List.of()) {
            @Override
            public List<String> detect(GatewayRequest r) {
                throw new IllegalStateException();
            }
        };
        var g = new AiGateway(detector, new RateLimiter(5, 1000, clock), r -> "x", null, log::add, clock);
        assertEquals(Status.REJECTED, g.complete(req(Purpose.ITEM_GEN, null, List.of(), List.of())).status());
    }

    @Test
    void rateLimitedAfterQuota() {
        var g = gw(2);
        g.complete(req(Purpose.ITEM_GEN, null, List.of(), List.of()));
        g.complete(req(Purpose.ITEM_GEN, null, List.of(), List.of()));
        assertEquals(Status.RATE_LIMITED, g.complete(req(Purpose.ITEM_GEN, null, List.of(), List.of())).status());
    }

    @Test
    void backendDownIsDegraded() {
        cloudDown = true;
        assertEquals(Status.DEGRADED, gw(5).complete(req(Purpose.ITEM_GEN, null, List.of(), List.of())).status());
    }

    @Test
    void auditHoldsFieldNamesButNoValues() {
        gw(5).complete(new GatewayRequest("math", Purpose.ITEM_GEN, null, List.of("answers"),
            List.of("SECRET-VALUE"), Map.of()));
        assertEquals(1, log.size());
        assertEquals(List.of("answers"), log.get(0).hitFieldNames());
        assertFalse(log.get(0).toString().contains("SECRET-VALUE"));
    }
}
