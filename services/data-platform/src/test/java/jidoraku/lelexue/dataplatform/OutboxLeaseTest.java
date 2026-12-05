package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.time.Duration;
import java.time.Instant;
import org.junit.jupiter.api.Test;

/** D-04a：租约认领语义（内存实现；MySQL 并发用例属 D-04b）。 */
class OutboxLeaseTest {

    private static final Instant T0 = Instant.parse("2026-12-05T10:00:00Z");
    private static final Duration LEASE = Duration.ofSeconds(60);

    private static MasteryChangedEvent ev(String id) {
        return new MasteryChangedEvent(id, "u1", "math", new KnowledgePointId("math.g3.v1.u01.k001"), 1, T0);
    }

    @Test
    void secondInstanceCannotClaimLeasedRecords() {
        InMemoryOutboxStore store = new InMemoryOutboxStore();
        store.append(ev("e1"), T0);
        store.append(ev("e2"), T0);
        assertEquals(1, store.claim("A", 1, T0, LEASE).size());
        var b = store.claim("B", 10, T0, LEASE);
        assertEquals(1, b.size());
        assertEquals("e2", b.get(0).event().eventId());
    }

    @Test
    void expiredLeaseCanBeReclaimedAndOldOwnerWriteBackIsIgnored() {
        InMemoryOutboxStore store = new InMemoryOutboxStore();
        store.append(ev("e1"), T0);
        assertEquals(1, store.claim("A", 10, T0, LEASE).size());
        Instant later = T0.plusSeconds(61);
        assertEquals(1, store.claim("B", 10, later, LEASE).size());
        assertFalse(store.markSent("e1", "A", later));
        assertEquals(OutboxRecord.Status.PENDING, store.pending(10).get(0).status());
        assertTrue(store.markSent("e1", "B", later));
        assertTrue(store.pending(10).isEmpty());
    }
}
