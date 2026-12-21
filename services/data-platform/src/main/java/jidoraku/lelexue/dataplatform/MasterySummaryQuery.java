package jidoraku.lelexue.dataplatform;

import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.sun.net.httpserver.HttpHandler;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import javax.sql.DataSource;

/**
 * D-30 掌握度汇总只读接口：GET {@link #PATH}?userId=，按学科分组返回已达到的最高星级
 * （subjects 对象，键为学科，值为 knowledgePointId、level、achievedAt 的列表；契约 growth-page.md §2）。
 * 身份只取自 Authorization: Bearer 令牌：学生只能读自己；家长只能读名下已关联学生（identity Link）；其他 403；
 * 无令牌或失效 401；会话库或关联库暂时不可用 503。userId 缺省时读令牌本人。只返回三个字段，不含作答明细。
 */
public final class MasterySummaryQuery {

    public static final String PATH = "/api/data-platform/mastery/summary";

    public record Response(int status, String body) {
    }

    private final SessionVerifier sessions;
    private final GuardianLinks links;
    private final DataSource dataSource;

    public MasterySummaryQuery(SessionVerifier sessions, GuardianLinks links, DataSource dataSource) {
        this.sessions = sessions;
        this.links = links;
        this.dataSource = dataSource;
    }

    public Response fetch(String token, String requestedUserId) {
        String caller;
        String target;
        try {
            caller = token == null || token.isBlank() ? null : sessions.userIdOf(token).orElse(null);
            if (caller == null) return outcome(ReceiveResult.UNAUTHORIZED);
            target = requestedUserId == null || requestedUserId.isBlank() ? caller : requestedUserId;
            if (!target.equals(caller) && !links.isGuardianOf(caller, target)) {
                return outcome(ReceiveResult.FORBIDDEN);
            }
        } catch (RuntimeException ex) {
            return outcome(ReceiveResult.RETRY);
        }
        // 每个 (学科, 知识点) 只取达到过的最高星级；只看「达到过」，不回退
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT o.subject, o.knowledge_point_id, o.level, MIN(o.achieved_at) AS at FROM outbox_event o "
                             + "WHERE o.user_id = ? AND o.level = (SELECT MAX(m.level) FROM outbox_event m "
                             + "WHERE m.user_id = o.user_id AND m.subject = o.subject AND m.knowledge_point_id = o.knowledge_point_id) "
                             + "GROUP BY o.subject, o.knowledge_point_id, o.level ORDER BY o.subject, at DESC, o.knowledge_point_id")) {
            ps.setString(1, target);
            ObjectNode subjects = AuthedJsonReceiver.MAPPER.createObjectNode();
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    String subject = rs.getString(1);
                    ArrayNode arr = subjects.has(subject) ? (ArrayNode) subjects.get(subject) : subjects.putArray(subject);
                    ObjectNode o = arr.addObject();
                    o.put("knowledgePointId", rs.getString(2));
                    o.put("level", rs.getInt(3));
                    o.put("achievedAt", rs.getObject(4, LocalDateTime.class).toInstant(ZoneOffset.UTC).toString());
                }
            }
            ObjectNode root = AuthedJsonReceiver.MAPPER.createObjectNode();
            root.set("subjects", subjects);
            return new Response(200, root.toString());
        } catch (SQLException ex) {
            return outcome(ReceiveResult.RETRY);
        }
    }

    private static Response outcome(ReceiveResult r) {
        return new Response(r.status, "{\"outcome\":\"" + r.label + "\"}");
    }

    static String queryParam(String rawQuery, String name) {
        if (rawQuery == null) return null;
        for (String kv : rawQuery.split("&")) {
            int i = kv.indexOf('=');
            if (i > 0 && kv.substring(0, i).equals(name)) {
                return URLDecoder.decode(kv.substring(i + 1), StandardCharsets.UTF_8);
            }
        }
        return null;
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
                Response r = fetch(token, queryParam(ex.getRequestURI().getRawQuery(), "userId"));
                byte[] out = r.body().getBytes(StandardCharsets.UTF_8);
                ex.getResponseHeaders().add("Content-Type", "application/json");
                ex.getResponseHeaders().add("Cache-Control", "no-store");
                ex.sendResponseHeaders(r.status(), out.length);
                ex.getResponseBody().write(out);
            }
        };
    }
}
