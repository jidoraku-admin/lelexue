package jidoraku.lelexue.aigateway;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;

class RetrieveTest {
    private final List<AuditLog.Entry> log = new ArrayList<>();
    private final int[] calls = {0};

    private AiGateway gw(boolean withIndex) {
        Clock clock = Clock.fixed(Instant.parse("2026-12-11T00:00:00Z"), ZoneOffset.UTC);
        ModelBackend cloud = new ModelBackend() {
            public String complete(GatewayRequest r) { return "ok"; }
            public List<List<Double>> embed(GatewayRequest r) {
                calls[0]++;
                return List.of(List.of(1.0, 0.0));
            }
        };
        var g = new AiGateway(StudentDataDetector.withDefaults(), new RateLimiter(10, 60_000, clock),
            cloud, null, log::add, clock);
        if (withIndex) {
            var idx = new InMemoryContentIndex();
            idx.add("english", "a", "apple", Map.of("unit", "1"), List.of(1.0, 0.0));
            idx.add("english", "b", "banana", Map.of("unit", "2"), List.of(0.0, 1.0));
            idx.add("math", "m", "triangle", Map.of("unit", "1"), List.of(1.0, 0.0));
            g.withIndex(idx);
        }
        return g;
    }

    @Test
    void retrievesOnlyWithinSubjectOrderedByScore() {
        var r = gw(true).retrieve("english", "fruit", Map.of(), 5);
        assertEquals(Status.OK, r.status());
        assertEquals(List.of("a", "b"), r.chunks().stream().map(Chunk::id).toList());
    }

    @Test
    void filterNarrowsResults() {
        var r = gw(true).retrieve("english", "fruit", Map.of("unit", "2"), 5);
        assertEquals(List.of("b"), r.chunks().stream().map(Chunk::id).toList());
    }

    @Test
    void forbiddenFilterKeyRejectedWithoutBackendCall() {
        var r = gw(true).retrieve("english", "fruit", Map.of("answers", "x"), 5);
        assertEquals(Status.REJECTED, r.status());
        assertTrue(r.rejectedFields().contains("answers"));
        assertEquals(0, calls[0]);
    }

    @Test
    void notAvailableWithoutIndex() {
        assertEquals(Status.NOT_AVAILABLE, gw(false).retrieve("english", "q", Map.of(), 3).status());
    }
}
