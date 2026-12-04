package jidoraku.lelexue.identity;

import javax.sql.DataSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;

/**
 * 登录会话（identity.md §3，S-31-a）：签发、刷新、登出。
 * 令牌为 32 字节随机数，库中只存 SHA-256。刷新即轮换：旧令牌立即作废，返回新令牌。
 * 过期或已撤销的令牌一律按 invalid_session 处理。
 */
@Service
public class SessionService {

    public static final String INVALID_SESSION = "invalid_session";

    public record Session(String token, String userId, AccountKind kind, Instant expiresAt) {}

    private final DataSource dataSource;
    private final Duration ttl;
    private final Clock clock;
    private final SecureRandom random = new SecureRandom();

    @Autowired
    public SessionService(DataSource dataSource,
                          @Value("${identity.session-ttl-minutes:120}") long ttlMinutes) {
        this(dataSource, Duration.ofMinutes(ttlMinutes), Clock.systemUTC());
    }

    SessionService(DataSource dataSource, Duration ttl, Clock clock) {
        this.dataSource = dataSource;
        this.ttl = ttl;
        this.clock = clock;
    }

    /** 为已通过登录校验的账号签发新会话。 */
    public Session issue(String userId, AccountKind kind) {
        byte[] raw = new byte[32];
        random.nextBytes(raw);
        String token = Base64.getUrlEncoder().withoutPadding().encodeToString(raw);
        Instant now = clock.instant();
        Instant expires = now.plus(ttl);
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "INSERT INTO identity_session (token_hash, user_id, kind, issued_at, expires_at) VALUES (?, ?, ?, ?, ?)")) {
            ps.setString(1, hash(token));
            ps.setString(2, userId);
            ps.setString(3, kind.name());
            ps.setTimestamp(4, Timestamp.from(now));
            ps.setTimestamp(5, Timestamp.from(expires));
            ps.executeUpdate();
        } catch (SQLException e) {
            throw new IdentityException("session issue failed: " + e.getMessage());
        }
        return new Session(token, userId, kind, expires);
    }

    /** 校验令牌，返回有效会话；无效、过期或已撤销抛 invalid_session。不轮换。 */
    public Session validate(String token) {
        if (token == null || token.isEmpty()) {
            throw new CredentialException(INVALID_SESSION);
        }
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT user_id, kind, expires_at FROM identity_session "
                             + "WHERE token_hash = ? AND revoked_at IS NULL AND expires_at > ?")) {
            ps.setString(1, hash(token));
            ps.setTimestamp(2, Timestamp.from(clock.instant()));
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new CredentialException(INVALID_SESSION);
                }
                return new Session(token, rs.getString(1), AccountKind.valueOf(rs.getString(2)),
                        rs.getTimestamp(3).toInstant());
            }
        } catch (SQLException e) {
            throw new IdentityException("session lookup failed: " + e.getMessage());
        }
    }

    /** 刷新：先原子撤销旧令牌，成功才签发新令牌；同一旧令牌并发刷新只有一次成功。 */
    public Session refresh(String token) {
        Session old = validate(token);
        if (!revoke(token)) {
            throw new CredentialException(INVALID_SESSION);
        }
        return issue(old.userId(), old.kind());
    }

    /** 登出：撤销该令牌。令牌不存在或已撤销也视为成功（幂等）。 */
    public void logout(String token) {
        if (token != null && !token.isEmpty()) {
            revoke(token);
        }
    }

    /** 撤销账号的全部有效会话，可保留一个令牌（供 changePassword、重置口令接入，S-15-e）。 */
    public int revokeAll(String userId, String exceptToken) {
        String except = exceptToken == null ? "" : hash(exceptToken);
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "UPDATE identity_session SET revoked_at = ? "
                             + "WHERE user_id = ? AND revoked_at IS NULL AND token_hash <> ?")) {
            ps.setTimestamp(1, Timestamp.from(clock.instant()));
            ps.setString(2, userId);
            ps.setString(3, except);
            return ps.executeUpdate();
        } catch (SQLException e) {
            throw new IdentityException("session revoke failed: " + e.getMessage());
        }
    }

    private boolean revoke(String token) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "UPDATE identity_session SET revoked_at = ? WHERE token_hash = ? AND revoked_at IS NULL")) {
            ps.setTimestamp(1, Timestamp.from(clock.instant()));
            ps.setString(2, hash(token));
            return ps.executeUpdate() == 1;
        } catch (SQLException e) {
            throw new IdentityException("session revoke failed: " + e.getMessage());
        }
    }

    static String hash(String token) {
        try {
            return HexFormat.of().formatHex(
                    MessageDigest.getInstance("SHA-256").digest(token.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }
}
