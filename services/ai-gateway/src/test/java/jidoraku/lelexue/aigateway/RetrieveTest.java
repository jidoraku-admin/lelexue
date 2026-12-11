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

    /** 玩具向量：apple→[1,0]，banana→[0,1]，其余→[1,1]。 */
    private AiGateway gw() {
        Clock clock = Clock.fixed(Instant.parse("2026-12-11T00:00:00Z"), ZoneOffset.UTC);
        ModelBackend cloud = new ModelBackend() {
            public String complete(GatewayRequest r) { return "ok"; }
            public List<List<Double>> embed(GatewayRequest r) {
                List<List<Double>> out = new ArrayList<>();
                for (String t : r.texts()) {
                    out.add(t.contains("apple") ? List.of(1.0, 0.0) : t.contains("banana") ? List.of(0.0, 1.0)
                        : List.of(1.0, 1.0));
                }
                return out;
            }
        };
        return new AiGateway(StudentDataDetector.withDefaults(), new RateLimiter(50, 60_000, clock),
            cloud, null, log::add, clock);
    }

    private GatewayRequest req(String subject, Purpose p, List<String> fields, List<String> texts) {
        return new GatewayRequest(subject, p, null, fields, texts, Map.of());
    }

    @Test
    void retrievesNearestWithinSubjectOnly() {
        var g = gw();
        assertEquals(Status.OK, g.indexContent(
            req("english", Purpose.EMBED_CONTENT, List.of("stem"), List.of("apple pie", "banana split")),
            List.of("e1", "e2")).status());
        g.indexContent(req("math", Purpose.EMBED_CONTENT, List.of("stem"), List.of("apple math")), List.of("m1"));

        var r = g.retrieve(req("english", Purpose.EMBED_CONTENT, List.of("q"), List.of("an apple")), 5);
        assertEquals(Status.OK, r.status());
        assertEquals(List.of("e1", "e2"), r.chunks().stream().map(ContentIndex.Chunk::id).toList());
        assertTrue(r.chunks().get(0).score() > r.chunks().get(1).score());
        assertEquals(1, g.retrieve(req("english", Purpose.EMBED_CONTENT, List.of("q"), List.of("an apple")), 1)
            .chunks().size());
    }

    @Test
    void studentDataQueryAndBadInputRejected() {
        var g = gw();
        g.indexContent(req("english", Purpose.EMBED_CONTENT, List.of("stem"), List.of("apple")), List.of("e1"));
        var hit = g.retrieve(req("english", Purpose.EMBED_CONTENT, List.of("answers"), List.of("apple")), 3);
        assertEquals(Status.REJECTED, hit.status());
        assertTrue(hit.chunks().isEmpty());
        assertEquals(Status.REJECTED,
            g.retrieve(req("english", Purpose.EMBED_CONTENT, List.of("q"), List.of("a", "b")), 3).status());
        assertEquals(Status.REJECTED, g.retrieve(req("english", Purpose.HINT, List.of("q"), List.of("apple")), 3).status());
        assertEquals(Status.REJECTED, g.indexContent(
            req("english", Purpose.EMBED_CONTENT, List.of("stem"), List.of("a", "b")), List.of("x")).status());
    }
}
