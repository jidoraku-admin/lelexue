package jidoraku.lelexue.dataplatform;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.sun.net.httpserver.HttpHandler;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import javax.sql.DataSource;

/**
 * D-33 账号数据导出（数据平台侧，与 S-74-c 配合）：GET {@link #PATH}，返回调用者本人在数据平台的全部数据：
 * {userId, attempts, mastery, grants, analytics, progressSnapshots}。范围与 docs/architecture/shared/data-inventory.md
 * 中数据平台各表一致：答题（mastery_attempt）、掌握度（mastery_published、consumer_grant）、埋点（analytics_event）、
 * 进度快照（progress_snapshot）。不含他人数据：referral_reward 含被推荐人编号，不在本接口导出（由运营按人工流程受理）；
 * outbox_event 是 mastery_published 的投递副本，不重复导出。
 * 身份只取自 Authorization: Bearer 令牌，不接受请求里的 userId；无令牌或令牌失效 401，会话库暂时不可用 503。
 * 只读，不改任何数据，不涉及保留期（保留期数值【待律师定】，缺省不删）。
 */
public final class AccountDataExport {

    public static final String PATH = "/api/data-platform/account/export";

    /** 导出结果：status 为 HTTP 状态，body 为 JSON 文本。 */
    public record Response(int status, String body) {
    }

    private final SessionVerifier sessions;
    private final DataSource dataSource;

    public AccountDataExport(SessionVerifier sessions, DataSource dataSource) {
        this.sessions = sessions;
        this.dataSource = dataSource;
    }

    public Response export(String token) {
        String owner;
        try {
            owner = token == null || token.isBlank() ? null : sessions.userIdOf(token).orElse(null);
        } catch (RuntimeException ex) {
            return outcome(ReceiveResult.RETRY);
        }
        if (owner == null) return outcome(ReceiveResult.UNAUTHORIZED);
        try (Connection c = dataSource.getConnection()) {
            ObjectNode root = AuthedJsonReceiver.MAPPER.createObjectNode();
            root.put("userId", owner);
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT subject, knowledge_point_id, attempt_id, item_type, correct, answered_at "
                            + "FROM mastery_attempt WHERE user_id = ? ORDER BY id")) {
                ps.setString(1, owner);
                ArrayNode a = root.putArray("attempts");
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        ObjectNode o = a.addObject();
                        o.put("subject", rs.getString(1));
                        o.put("knowledgePointId", rs.getString(2));
                        o.put("attemptId", rs.getString(3));
                        o.put("itemType", rs.getString(4));
                        o.put("correct", rs.getBoolean(5));
                        o.put("answeredAt", ts(rs, 6));
                    }
                }
            }
            levels(c, owner, root.putArray("mastery"), "mastery_published", "published_at", "publishedAt");
            levels(c, owner, root.putArray("grants"), "consumer_grant", "granted_at", "grantedAt");
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT event_id, subject, event_type, unit_code, props_json, occurred_at, received_at "
                            + "FROM analytics_event WHERE user_id = ? ORDER BY occurred_at, event_id")) {
                ps.setString(1, owner);
                ArrayNode a = root.putArray("analytics");
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        ObjectNode o = a.addObject();
                        o.put("eventId", rs.getString(1));
                        o.put("subject", rs.getString(2));
                        o.put("eventType", rs.getString(3));
                        o.put("unit", rs.getString(4));
                        o.set("props", AuthedJsonReceiver.MAPPER.readTree(rs.getString(5)));
                        o.put("occurredAt", ts(rs, 6));
                        o.put("receivedAt", ts(rs, 7));
                    }
                }
            }
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT unit_code, progress_json, updated_at FROM progress_snapshot "
                            + "WHERE user_id = ? ORDER BY unit_code")) {
                ps.setString(1, owner);
                ArrayNode a = root.putArray("progressSnapshots");
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        ObjectNode o = a.addObject();
                        o.put("unit", rs.getString(1));
                        JsonNode p = AuthedJsonReceiver.MAPPER.readTree(rs.getString(2));
                        o.set("progress", p);
                        o.put("updatedAt", ts(rs, 3));
                    }
                }
            }
            return new Response(200, root.toString());
        } catch (SQLException | IOException ex) {
            return outcome(ReceiveResult.RETRY);
        }
    }

    /** mastery_published 与 consumer_grant 同形：(subject, knowledge_point_id, level, 时间列)。表名与列名为常量，不来自请求。 */
    private static void levels(Connection c, String owner, ArrayNode out, String table, String timeCol, String timeKey)
            throws SQLException {
        try (PreparedStatement ps = c.prepareStatement(
                "SELECT subject, knowledge_point_id, level, " + timeCol + " FROM " + table
                        + " WHERE user_id = ? ORDER BY subject, knowledge_point_id, level")) {
            ps.setString(1, owner);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    ObjectNode o = out.addObject();
                    o.put("subject", rs.getString(1));
                    o.put("knowledgePointId", rs.getString(2));
                    o.put("level", rs.getInt(3));
                    o.put(timeKey, ts(rs, 4));
                }
            }
        }
    }

    private static String ts(ResultSet rs, int col) throws SQLException {
        return rs.getObject(col, LocalDateTime.class).toInstant(ZoneOffset.UTC).toString();
    }

    private static Response outcome(ReceiveResult r) {
        return new Response(r.status, "{\"outcome\":\"" + r.label + "\"}");
    }

    /** JDK HttpServer 处理器：只接受 GET；令牌取自 Authorization: Bearer。 */
    public HttpHandler httpHandler() {
        return ex -> {
            try (ex) {
                if (!"GET".equals(ex.getRequestMethod())) {
                    ex.sendResponseHeaders(405, -1);
                    return;
                }
                String auth = ex.getRequestHeaders().getFirst("Authorization");
                String token = auth != null && auth.regionMatches(true, 0, "Bearer ", 0, 7)
                        ? auth.substring(7).trim() : null;
                Response r = export(token);
                byte[] out = r.body().getBytes(StandardCharsets.UTF_8);
                ex.getResponseHeaders().add("Content-Type", "application/json");
                ex.getResponseHeaders().add("Cache-Control", "no-store");
                ex.sendResponseHeaders(r.status(), out.length);
                ex.getResponseBody().write(out);
            }
        };
    }
}
