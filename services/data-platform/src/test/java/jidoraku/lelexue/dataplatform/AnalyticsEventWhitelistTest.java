package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertThrows;

import java.time.Instant;
import java.util.Map;
import org.junit.jupiter.api.Test;

/** 英语 20.4 上报的两类新事件与新属性键须被接收端接受；未知项仍被拒收。 */
class AnalyticsEventWhitelistTest {

    private static AnalyticsEvent make(String type, Map<String, Object> props) {
        return new AnalyticsEvent("e1", "u1", "english", type, "g3a-u1", props,
                Instant.parse("2026-12-05T00:00:00Z"));
    }

    @Test
    void acceptsDiagnosticComplete() {
        assertDoesNotThrow(() -> make("diagnostic_complete",
                Map.of("startBand", 2, "answered", 8, "stoppedEarly", false)));
    }

    @Test
    void acceptsFirstOutpostComplete() {
        assertDoesNotThrow(() -> make("first_outpost_complete",
                Map.of("attempts", 3, "elapsedSeconds", 240, "withinBudget", true)));
    }

    @Test
    void stillRejectsUnknownTypeAndKey() {
        assertThrows(IllegalArgumentException.class, () -> make("nope", Map.of()));
        assertThrows(IllegalArgumentException.class, () -> make("login", Map.of("name", "x")));
    }
}
