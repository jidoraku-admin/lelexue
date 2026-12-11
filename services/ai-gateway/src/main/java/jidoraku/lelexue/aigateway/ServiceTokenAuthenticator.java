package jidoraku.lelexue.aigateway;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Clock;
import java.time.Instant;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicLong;

/**
 * 内网服务令牌鉴权（ai-gateway.md 第 9 节）：令牌缺失、过期、或与请求 subject 不匹配一律拒绝，
 * 只累计拒绝次数，不记录请求内容与令牌。令牌由部署环境注入。
 */
public final class ServiceTokenAuthenticator {
    /** 一个服务令牌：绑定唯一 subject，可选过期时间（null 为不过期，由部署轮换）。 */
    public record ServiceToken(String subject, String token, Instant expiresAt) {}

    private final Map<String, ServiceToken> byToken;
    private final Clock clock;
    private final AtomicLong rejected = new AtomicLong();

    public ServiceTokenAuthenticator(Iterable<ServiceToken> tokens, Clock clock) {
        Map<String, ServiceToken> m = new ConcurrentHashMap<>();
        for (ServiceToken t : tokens) {
            if (t.token() == null || t.token().isBlank() || t.subject() == null) {
                throw new IllegalArgumentException("invalid service token entry");
            }
            m.put(sha(t.token()), t);
        }
        this.byToken = m;
        this.clock = clock;
    }

    /** 通过则返回 true；任何不通过计一次拒绝。 */
    public boolean authorize(String presentedToken, String requestSubject) {
        boolean ok = check(presentedToken, requestSubject);
        if (!ok) {
            rejected.incrementAndGet();
        }
        return ok;
    }

    public long rejectedCount() { return rejected.get(); }

    private boolean check(String presented, String requestSubject) {
        if (presented == null || presented.isBlank() || requestSubject == null) {
            return false;
        }
        ServiceToken t = byToken.get(sha(presented));
        if (t == null) {
            return false;
        }
        // 摘要命中后再做常量时间比对，避免依赖 Map 的比较时序
        if (!MessageDigest.isEqual(t.token().getBytes(StandardCharsets.UTF_8),
                presented.getBytes(StandardCharsets.UTF_8))) {
            return false;
        }
        if (t.expiresAt() != null && !clock.instant().isBefore(t.expiresAt())) {
            return false;
        }
        return t.subject().equals(requestSubject);
    }

    private static String sha(String s) {
        try {
            byte[] d = MessageDigest.getInstance("SHA-256").digest(s.getBytes(StandardCharsets.UTF_8));
            return java.util.HexFormat.of().formatHex(d);
        } catch (java.security.NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }
}
