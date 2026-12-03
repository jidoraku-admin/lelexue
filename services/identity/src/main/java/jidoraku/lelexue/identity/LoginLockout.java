package jidoraku.lelexue.identity;

import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Supplier;

/**
 * 登录失败锁定（依据 0019 第 2 条：失败 5 次锁定 15 分钟）。
 *
 * 按登录名（小写）记录。锁定期间的失败不再累计；锁定到期后自动解除。
 * 当前为内存实现，仅用于本地阶段；持久化随数据库接入一并完成。
 */
public final class LoginLockout {

    static final int MAX_FAILURES = 5;
    static final Duration LOCK_FOR = Duration.ofMinutes(15);

    private final Supplier<Instant> now;
    private final Map<String, State> states = new ConcurrentHashMap<>();

    public LoginLockout() {
        this(Instant::now);
    }

    LoginLockout(Supplier<Instant> now) {
        this.now = now;
    }

    public boolean isLocked(String loginName) {
        State s = states.get(key(loginName));
        return s != null && s.lockedUntil != null && now.get().isBefore(s.lockedUntil);
    }

    public void recordFailure(String loginName) {
        Instant current = now.get();
        states.compute(key(loginName), (k, s) -> {
            State next = s == null ? new State() : s;
            if (next.lockedUntil != null && current.isBefore(next.lockedUntil)) {
                return next;
            }
            next.lockedUntil = null;
            next.failures++;
            if (next.failures >= MAX_FAILURES) {
                next.failures = 0;
                next.lockedUntil = current.plus(LOCK_FOR);
            }
            return next;
        });
    }

    public void recordSuccess(String loginName) {
        states.remove(key(loginName));
    }

    private static String key(String loginName) {
        return loginName == null ? "" : loginName.toLowerCase(java.util.Locale.ROOT);
    }

    private static final class State {
        int failures;
        Instant lockedUntil;
    }
}
