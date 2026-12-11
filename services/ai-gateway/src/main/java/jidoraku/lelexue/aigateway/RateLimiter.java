package jidoraku.lelexue.aigateway;

import java.time.Clock;
import java.util.HashMap;
import java.util.Map;

/** 按「学科 + 用途」固定窗口计数；配额数值由配置传入（第 6 节）。 */
public final class RateLimiter {
    private final int limitPerWindow;
    private final long windowMs;
    private final Clock clock;
    private final Map<String, long[]> state = new HashMap<>(); // [windowStart, count]

    public RateLimiter(int limitPerWindow, long windowMs, Clock clock) {
        this.limitPerWindow = limitPerWindow;
        this.windowMs = windowMs;
        this.clock = clock;
    }

    public synchronized boolean tryAcquire(String subject, Purpose purpose) {
        long now = clock.millis();
        long[] s = state.computeIfAbsent(subject + "|" + purpose, k -> new long[] {now, 0});
        if (now - s[0] >= windowMs) {
            s[0] = now;
            s[1] = 0;
        }
        if (s[1] >= limitPerWindow) {
            return false;
        }
        s[1]++;
        return true;
    }
}
