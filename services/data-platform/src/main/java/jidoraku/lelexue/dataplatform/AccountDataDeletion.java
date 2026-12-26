package jidoraku.lelexue.dataplatform;

import com.fasterxml.jackson.databind.JsonNode;
import com.sun.net.httpserver.HttpHandler;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Clock;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import javax.sql.DataSource;

/**
 * D-32 账号数据删除（数据平台侧，与 S-74-b 配合）：POST {@link #PATH}，请求体 {"userId":"..."}，
 * 请求头 X-Ops-Token 为运营令牌（环境变量 DATA_PLATFORM_OPS_TOKEN；未配置则本接口关闭，返回 503 disabled）。
 * 删除某学生在数据平台的全部数据，范围与 docs/architecture/shared/data-inventory.md 一致：
 * mastery_attempt、mastery_published、consumer_grant、outbox_event、analytics_event、progress_snapshot，
 * referral_reward（该学生作为推荐人或被推荐人的行），以及 eventId 中含该学生编号的 consumer_processed_event。
 * 单个事务内完成；幂等（再次调用返回 200，删除 0 行）；失败回滚，可重试。每次调用写一条 account_deletion_audit
 * （只记时间、操作者、目标编号、删除行数，不记内容）。不涉及保留期（保留期数值与删除后是否保留审计【待律师定】，缺省不删）。
 */
public final class AccountDataDeletion {

    public static final String PATH = "/api/data-platform/account/delete";
    static final String OPERATOR = "ops-token";

    /** status 为 HTTP 状态，body 为 JSON 文本。 */
    public record Response(int status, String body) {
    }

    private static final String[] BY_USER = {
        "mastery_attempt", "mastery_published", "consumer_grant", "outbox_event", "analytics_event", "progress_snapshot"
    };

    private final DataSource dataSource;
    private final Clock clock;
    private final byte[] opsToken;

    /** opsToken 为空表示未配置，接口关闭。 */
    public AccountDataDeletion(DataSource dataSource, Clock clock, String opsToken) {
        this.dataSource = dataSource;
        this.clock = clock;
        this.opsToken = opsToken == null || opsToken.isBlank() ? null : opsToken.trim().getBytes(StandardCharsets.UTF_8);
    }

    public Response delete(String presentedToken, String json) {
        if (opsToken == null) return new Response(503, "{\"outcome\":\"disabled\"}");
        if (presentedToken == null
                || !MessageDigest.isEqual(opsToken, presentedToken.trim().getBytes(StandardCharsets.UTF_8))) {
            return outcome(ReceiveResult.UNAUTHORIZED);
        }
        String userId;
        try {
            JsonNode n = AuthedJsonReceiver.MAPPER.readTree(json);
            JsonNode u = n == null ? null : n.get("userId");
            if (u == null || !u.isTextual() || u.asText().isBlank() || u.asText().length() > 64) {
                return outcome(ReceiveResult.REJECTED);
            }
            userId = u.asText();
        } catch (IOException | RuntimeException ex) {
            return outcome(ReceiveResult.REJECTED);
        }
        try (Connection c = dataSource.getConnection()) {
            c.setAutoCommit(false);
            try {
                int rows = 0;
                // 先删 consumer_processed_event：它的 eventId 要从仍在的三张表里取。
                rows += update(c, "DELETE FROM consumer_processed_event WHERE event_id IN ("
                        + "SELECT event_id FROM outbox_event WHERE user_id = ? "
                        + "UNION SELECT event_id FROM consumer_grant WHERE user_id = ? "
                        + "UNION SELECT event_id FROM mastery_published WHERE user_id = ?)", userId, userId, userId);
                for (String t : BY_USER) {
                    rows += update(c, "DELETE FROM " + t + " WHERE user_id = ?", userId);
                }
                rows += update(c, "DELETE FROM referral_reward WHERE referrer_id = ? OR referee_id = ?", userId, userId);
                LocalDateTime now = LocalDateTime.ofInstant(clock.instant(), ZoneOffset.UTC);
                try (PreparedStatement ps = c.prepareStatement(
                        "INSERT INTO account_deletion_audit (target_user_id, operator, rows_deleted, deleted_at) "
                                + "VALUES (?,?,?,?)")) {
                    ps.setString(1, userId);
                    ps.setString(2, OPERATOR);
                    ps.setInt(3, rows);
                    ps.setTimestamp(4, Timestamp.valueOf(now));
                    ps.executeUpdate();
                }
                c.commit();
                return new Response(200, "{\"outcome\":\"deleted\",\"rowsDeleted\":" + rows + "}");
            } catch (SQLException | RuntimeException ex) {
                c.rollback();
                throw ex;
            }
        } catch (SQLException | RuntimeException ex) {
            return outcome(ReceiveResult.RETRY);
        }
    }

    private static int update(Connection c, String sql, String... args) throws SQLException {
        try (PreparedStatement ps = c.prepareStatement(sql)) {
            for (int i = 0; i < args.length; i++) ps.setString(i + 1, args[i]);
            return ps.executeUpdate();
        }
    }

    private static Response outcome(ReceiveResult r) {
        return new Response(r.status, "{\"outcome\":\"" + r.label + "\"}");
    }

    /** JDK HttpServer 处理器：只接受 POST；请求体上限同 {@link AuthedJsonReceiver#MAX_BODY_BYTES}。 */
    public HttpHandler httpHandler() {
        return ex -> {
            try (ex) {
                if (!"POST".equals(ex.getRequestMethod())) {
                    ex.sendResponseHeaders(405, -1);
                    return;
                }
                byte[] in = ex.getRequestBody().readNBytes(AuthedJsonReceiver.MAX_BODY_BYTES + 1);
                Response r = in.length > AuthedJsonReceiver.MAX_BODY_BYTES
                        ? outcome(ReceiveResult.REJECTED)
                        : delete(ex.getRequestHeaders().getFirst("X-Ops-Token"), new String(in, StandardCharsets.UTF_8));
                byte[] out = r.body().getBytes(StandardCharsets.UTF_8);
                ex.getResponseHeaders().add("Content-Type", "application/json");
                ex.getResponseHeaders().add("Cache-Control", "no-store");
                ex.sendResponseHeaders(r.status(), out.length);
                ex.getResponseBody().write(out);
            }
        };
    }
}
