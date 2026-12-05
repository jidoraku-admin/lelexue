package jidoraku.lelexue.dataplatform;

import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public final class InMemoryOutboxStore implements OutboxStore {

    static final Duration SENT_RETENTION = RetentionPolicy.DEFAULT.sent();
    static final Duration DEAD_RETENTION = RetentionPolicy.DEFAULT.dead();

    private final RetentionPolicy retention;

    public InMemoryOutboxStore() {
        this(RetentionPolicy.DEFAULT);
    }

    public InMemoryOutboxStore(RetentionPolicy retention) {
        this.retention = retention;
    }

    private final Map<String, OutboxRecord> records = new LinkedHashMap<>();
    private final Map<String, String> leaseOwner = new HashMap<>();
    private final Map<String, Instant> leaseUntil = new HashMap<>();

    @Override
    public synchronized void append(MasteryChangedEvent event, Instant now) {
        records.putIfAbsent(event.eventId(),
                new OutboxRecord(event, OutboxRecord.Status.PENDING, 0, now, now, null));
    }

    @Override
    public synchronized List<OutboxRecord> pending(int limit) {
        List<OutboxRecord> out = new ArrayList<>();
        for (OutboxRecord r : records.values()) {
            if (r.status() == OutboxRecord.Status.PENDING) {
                out.add(r);
                if (out.size() >= limit) break;
            }
        }
        return out;
    }

    @Override
    public synchronized List<OutboxRecord> claim(String instanceId, int limit, Instant now, Duration lease) {
        List<OutboxRecord> out = new ArrayList<>();
        for (OutboxRecord r : records.values()) {
            String id = r.event().eventId();
            Instant until = leaseUntil.get(id);
            if (r.status() == OutboxRecord.Status.PENDING && (until == null || until.isBefore(now))) {
                leaseOwner.put(id, instanceId);
                leaseUntil.put(id, now.plus(lease));
                out.add(r);
                if (out.size() >= limit) break;
            }
        }
        return out;
    }

    @Override
    public synchronized boolean markSent(String eventId, String instanceId, Instant now) {
        if (!instanceId.equals(leaseOwner.get(eventId))) return false;
        markSent(eventId, now);
        return true;
    }

    @Override
    public synchronized boolean markFailed(String eventId, String instanceId, String reason, int maxAttempts, Instant now) {
        if (!instanceId.equals(leaseOwner.get(eventId))) return false;
        markFailed(eventId, reason, maxAttempts, now);
        return true;
    }

    private void clearLease(String eventId) {
        leaseOwner.remove(eventId);
        leaseUntil.remove(eventId);
    }

    @Override
    public synchronized void markSent(String eventId, Instant now) {
        clearLease(eventId);
        OutboxRecord r = records.get(eventId);
        if (r != null) {
            records.put(eventId, r.withStatus(OutboxRecord.Status.SENT, r.attempts() + 1, now, null));
        }
    }

    @Override
    public synchronized void markFailed(String eventId, String reason, int maxAttempts, Instant now) {
        clearLease(eventId);
        OutboxRecord r = records.get(eventId);
        if (r == null) return;
        int attempts = r.attempts() + 1;
        OutboxRecord.Status next = attempts >= maxAttempts ? OutboxRecord.Status.DEAD : OutboxRecord.Status.PENDING;
        records.put(eventId, r.withStatus(next, attempts, now, reason));
    }

    @Override
    public synchronized void purge(Instant now) {
        records.values().removeIf(r ->
                (r.status() == OutboxRecord.Status.SENT && r.updatedAt().isBefore(now.minus(retention.sent())))
                        || (r.status() == OutboxRecord.Status.DEAD && r.updatedAt().isBefore(now.minus(retention.dead()))));
    }

    @Override
    public synchronized List<OutboxRecord> deadLetters() {
        List<OutboxRecord> out = new ArrayList<>();
        for (OutboxRecord r : records.values()) {
            if (r.status() == OutboxRecord.Status.DEAD) out.add(r);
        }
        return out;
    }
}
