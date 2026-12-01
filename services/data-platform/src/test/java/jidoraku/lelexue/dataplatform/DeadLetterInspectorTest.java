package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.time.Instant;
import java.util.List;
import org.junit.jupiter.api.Test;

class DeadLetterInspectorTest {

    private static final Instant T0 = Instant.parse("2026-11-22T10:00:00Z");

    private static MasteryChangedEvent ev(String id) {
        return new MasteryChangedEvent(id, "u1", "math", new KnowledgePointId("math.g3.v1.u01.k001"), 1, T0);
    }

    /** 造一个死信：maxAttempts=1，一次失败即进入死信。 */
    private static void deadLetter(InMemoryOutboxStore store, String id, String error) {
        store.append(ev(id), T0);
        store.markFailed(id, error, 1, T0);
    }

    @Test
    void listsOnlyDeadLettersInOrder() {
        InMemoryOutboxStore store = new InMemoryOutboxStore();
        store.append(ev("pending-1"), T0);
        deadLetter(store, "dead-1", "boom");
        deadLetter(store, "dead-2", "bang");

        List<DeadLetterInspector.DeadLetterEntry> entries = DeadLetterInspector.list(store, 10);

        assertEquals(List.of("dead-1", "dead-2"), entries.stream().map(DeadLetterInspector.DeadLetterEntry::eventId).toList());
        assertEquals("boom", entries.get(0).lastError());
        assertEquals(1, entries.get(0).attempts());
        assertEquals("math.g3.v1.u01.k001", entries.get(0).knowledgePointId());
    }

    @Test
    void limitCapsTheListing() {
        InMemoryOutboxStore store = new InMemoryOutboxStore();
        deadLetter(store, "d1", "e");
        deadLetter(store, "d2", "e");
        deadLetter(store, "d3", "e");
        assertEquals(2, DeadLetterInspector.list(store, 2).size());
    }

    @Test
    void emptyStoreRendersHeaderAndZeroCount() {
        String text = DeadLetterInspector.render(DeadLetterInspector.list(new InMemoryOutboxStore(), 5));
        assertTrue(text.startsWith("event_id\tuser_id\t"));
        assertTrue(text.endsWith("共 0 条死信\n"));
    }

    @Test
    void rendersOneTabSeparatedRowPerDeadLetterAndSanitizesError() {
        InMemoryOutboxStore store = new InMemoryOutboxStore();
        deadLetter(store, "d1", "line1\nline2\tx");

        String text = DeadLetterInspector.render(DeadLetterInspector.list(store, 5));
        String[] lines = text.split("\n");
        assertEquals(3, lines.length);
        String[] cols = lines[1].split("\t", -1);
        assertEquals(9, cols.length);
        assertEquals("d1", cols[0]);
        assertEquals("line1 line2 x", cols[8]);
    }

    @Test
    void truncatesLongErrors() {
        String longError = "x".repeat(500);
        String sanitized = DeadLetterInspector.sanitize(longError);
        assertEquals(DeadLetterInspector.MAX_ERROR_CHARS + 1, sanitized.length());
        assertEquals("", DeadLetterInspector.sanitize(null));
    }

    @Test
    void rejectsLimitOutOfRange() {
        InMemoryOutboxStore store = new InMemoryOutboxStore();
        assertThrows(IllegalArgumentException.class, () -> DeadLetterInspector.list(store, 0));
        assertThrows(IllegalArgumentException.class, () -> DeadLetterInspector.list(store, 1001));
    }

    @Test
    void parsesArgumentsWithDefaultLimit() {
        DeadLetterInspector.Options o = DeadLetterInspector.parseArgs(new String[] {"jdbc:mysql://h/db", "reader"});
        assertEquals("jdbc:mysql://h/db", o.jdbcUrl());
        assertEquals("reader", o.user());
        assertEquals(DeadLetterInspector.DEFAULT_LIMIT, o.limit());
    }

    @Test
    void rejectsBadArguments() {
        assertThrows(IllegalArgumentException.class, () -> DeadLetterInspector.parseArgs(new String[] {"only-url"}));
        assertThrows(IllegalArgumentException.class,
                () -> DeadLetterInspector.parseArgs(new String[] {"u", "r", "abc"}));
        assertThrows(IllegalArgumentException.class,
                () -> DeadLetterInspector.parseArgs(new String[] {"u", "r", "0"}));
        assertThrows(IllegalArgumentException.class,
                () -> DeadLetterInspector.parseArgs(new String[] {"u", "r", "5", "extra"}));
    }
}
