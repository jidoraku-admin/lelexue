package jidoraku.lelexue.dataplatform;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Clock;
import java.util.HexFormat;
import java.util.Optional;
import javax.sql.DataSource;

/**
 * 会话核对的真实实现（D-28，与共通 S-48-a 对齐）：只读查询身份服务的 identity_session，
 * 判定条件与 SessionService.validate 一致（令牌 SHA-256 十六进制、未撤销、未过期）。
 * 不保存、不记录令牌明文；数据库异常向上抛出，由接收端按 503 让客户端重试。
 * 要求 dataSource 对 identity_session 有只读权限（装配由部署处理）。
 */
public final class JdbcSessionVerifier implements SessionVerifier {

    private final DataSource dataSource;
    private final Clock clock;

    public JdbcSessionVerifier(DataSource dataSource, Clock clock) {
        this.dataSource = dataSource;
        this.clock = clock;
    }

    @Override
    public Optional<String> userIdOf(String token) {
        if (token == null || token.isEmpty()) return Optional.empty();
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT user_id FROM identity_session WHERE token_hash = ? AND revoked_at IS NULL AND expires_at > ?")) {
            ps.setString(1, hash(token));
            ps.setTimestamp(2, Timestamp.from(clock.instant()));
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? Optional.of(rs.getString(1)) : Optional.empty();
            }
        } catch (SQLException e) {
            throw new IllegalStateException("session lookup failed", e);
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
