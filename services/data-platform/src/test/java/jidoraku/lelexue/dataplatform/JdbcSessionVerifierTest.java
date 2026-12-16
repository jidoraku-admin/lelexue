package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.Statement;
import java.sql.Timestamp;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class JdbcSessionVerifierTest {

    private static final Instant NOW = Instant.parse("2026-12-16T10:00:00Z");
    private JdbcSessionVerifier verifier;
    private DataSource ds;

    @BeforeEach
    void setUp() throws Exception {
        ds = MysqlTestDatabase.reset();
        try (Connection c = ds.getConnection(); Statement s = c.createStatement()) {
            // 与 services/identity V5__session.sql 同结构（测试库里没有身份服务的迁移）
            s.execute("CREATE TABLE IF NOT EXISTS identity_session (id BIGINT AUTO_INCREMENT PRIMARY KEY, "
                    + "token_hash CHAR(64) NOT NULL, user_id VARCHAR(64) NOT NULL, kind VARCHAR(16) NOT NULL, "
                    + "issued_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3), expires_at TIMESTAMP(3) NOT NULL, "
                    + "revoked_at TIMESTAMP(3) NULL, UNIQUE KEY uk_session_token (token_hash))");
            s.execute("DELETE FROM identity_session");
        }
        verifier = new JdbcSessionVerifier(ds, Clock.fixed(NOW, ZoneOffset.UTC));
    }

    private void insert(String token, String user, Instant expires, Instant revoked) throws Exception {
        try (Connection c = ds.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "INSERT INTO identity_session (token_hash, user_id, kind, expires_at, revoked_at) VALUES (?,?,?,?,?)")) {
            ps.setString(1, JdbcSessionVerifier.hash(token));
            ps.setString(2, user);
            ps.setString(3, "STUDENT");
            ps.setTimestamp(4, Timestamp.from(expires));
            ps.setTimestamp(5, revoked == null ? null : Timestamp.from(revoked));
            ps.executeUpdate();
        }
    }

    @Test
    void validTokenReturnsOwner() throws Exception {
        insert("tok-ok", "u1", NOW.plusSeconds(3600), null);
        assertEquals("u1", verifier.userIdOf("tok-ok").orElseThrow());
    }

    @Test
    void expiredRevokedUnknownOrEmptyTokenIsRejected() throws Exception {
        insert("tok-exp", "u1", NOW.minusSeconds(1), null);
        insert("tok-rev", "u1", NOW.plusSeconds(3600), NOW.minusSeconds(10));
        assertTrue(verifier.userIdOf("tok-exp").isEmpty());
        assertTrue(verifier.userIdOf("tok-rev").isEmpty());
        assertTrue(verifier.userIdOf("nope").isEmpty());
        assertTrue(verifier.userIdOf("").isEmpty());
        assertTrue(verifier.userIdOf(null).isEmpty());
    }
}
