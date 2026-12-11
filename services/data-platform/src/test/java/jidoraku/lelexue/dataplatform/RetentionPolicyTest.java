package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.time.Duration;
import java.time.Instant;
import org.junit.jupiter.api.Test;

class RetentionPolicyTest {

    private static final Instant NOW = Instant.parse("2026-12-05T00:00:00Z");

    private static MasteryChangedEvent event(String id) {
        return new MasteryChangedEvent(id, "u1", "math", new KnowledgePointId("math.g3.v1.u01.k001"), 1, NOW);
    }

    @Test
    void defaultIsSevenAndThirtyDays() {
        assertEquals(Duration.ofDays(7), RetentionPolicy.DEFAULT.sent());
        assertEquals(Duration.ofDays(30), RetentionPolicy.DEFAULT.dead());
    }

    @Test
    void rejectsNonPositive() {
        assertThrows(IllegalArgumentException.class, () -> RetentionPolicy.ofDays(0, 30));
        assertThrows(IllegalArgumentException.class, () -> RetentionPolicy.ofDays(7, -1));
    }

    @Test
    void customRetentionControlsPurge() {
        InMemoryOutboxStore store = new InMemoryOutboxStore(RetentionPolicy.ofDays(1, 2));
        Instant old = NOW.minus(Duration.ofDays(3));
        store.append(event("sent"), old);
        store.markSent("sent", old);
        store.append(event("dead"), old);
        store.markFailed("dead", "x", 1, old);
        store.purge(NOW);
        assertTrue(store.deadLetters().isEmpty());
    }

    @Test
    void defaultRetentionKeepsRecentSent() {
        InMemoryOutboxStore store = new InMemoryOutboxStore();
        Instant t = NOW.minus(Duration.ofDays(3));
        store.append(event("sent"), t);
        store.markSent("sent", t);
        store.append(event("dead"), t);
        store.markFailed("dead", "x", 1, t);
        store.purge(NOW);
        assertEquals(1, store.deadLetters().size());
    }

    @Test
    void fromConfigUsesDefaultsWhenUnset() {
        assertEquals(RetentionPolicy.DEFAULT, RetentionPolicy.fromConfig(k -> null));
        assertEquals(RetentionPolicy.DEFAULT, RetentionPolicy.fromConfig(k -> " "));
    }

    @Test
    void fromConfigReadsValues() {
        java.util.Map<String, String> m = java.util.Map.of(
                RetentionPolicy.SENT_DAYS_KEY, "14", RetentionPolicy.DEAD_DAYS_KEY, " 60 ");
        assertEquals(RetentionPolicy.ofDays(14, 60), RetentionPolicy.fromConfig(m::get));
    }

    @Test
    void fromConfigRejectsInvalid() {
        assertThrows(IllegalArgumentException.class,
                () -> RetentionPolicy.fromConfig(k -> "abc"));
        assertThrows(IllegalArgumentException.class,
                () -> RetentionPolicy.fromConfig(k -> "0"));
    }
}
