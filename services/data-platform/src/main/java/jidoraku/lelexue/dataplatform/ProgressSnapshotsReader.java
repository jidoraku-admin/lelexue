package jidoraku.lelexue.dataplatform;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.sun.net.httpserver.HttpHandler;
import java.nio.charset.StandardCharsets;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.ZoneOffset;
import javax.sql.DataSource;

/**
 * D-29 进度快照取回：GET {@link #PATH}，返回调用者本人全部快照 [{unit, progress, updatedAt}]。
 * 身份只取自 Authorization: Bearer 会话令牌（SessionVerifier），不接受请求里的 userId。
 * 无令牌或令牌失效 401；会话核对暂时失败 503；查询只按令牌所属账号过滤。
 */
public final class ProgressSnapshotsReader {

    public static final String PATH = "/api/data-platform/progress/snapshots";

    /** 状态码与响应体（JSON）。 */
    public record Response(int status, String body) {
    }

    private final SessionVerifier sessions;
    private final DataSource dataSource;

    public ProgressSnapshotsReader(SessionVerifier sessions, DataSource dataSource) {
        this.sessions = sessions;
        this.dataSource = dataSource;
    }

    public Response read(String token) {
        String owner;
        try {
            owner = token == null || token.isBlank() ? null : sessions.userIdOf(token).orElse(null);
        } catch (RuntimeException ex) {
            return outcome(ReceiveResult.RETRY);
        }
        if (owner == null) return outcome(ReceiveResult.UNAUTHORIZED);
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT unit_code, progress_json, updated_at FROM progress_snapshot WHERE user_id = ? ORDER BY unit_code")) {
            ps.setString(1, owner);
            ArrayNode arr = AuthedJsonReceiver.MAPPER.createArrayNode();
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    ObjectNode o = arr.addObject();
                    o.put("unit", rs.getString(1));
                    JsonNode p = AuthedJsonReceiver.MAPPER.readTree(rs.getString(2));
                    o.set("progress", p);
                    o.put("updatedAt", rs.getObject(3, java.time.LocalDateTime.class).toInstant(ZoneOffset.UTC).toString());
                }
            }
            return new Response(200, AuthedJsonReceiver.MAPPER.writeValueAsString(arr));
        } catch (SQLException | java.io.IOException | RuntimeException ex) {
            return outcome(ReceiveResult.RETRY);
        }
    }

    private static Response outcome(ReceiveResult r) {
        return new Response(r.status, "{\"outcome\":\"" + r.label + "\"}");
    }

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
                Response r = read(token);
                byte[] out = r.body().getBytes(StandardCharsets.UTF_8);
                ex.getResponseHeaders().add("Content-Type", "application/json");
                ex.getResponseHeaders().add("Cache-Control", "no-store");
                ex.sendResponseHeaders(r.status(), out.length);
                ex.getResponseBody().write(out);
            }
        };
    }
}
