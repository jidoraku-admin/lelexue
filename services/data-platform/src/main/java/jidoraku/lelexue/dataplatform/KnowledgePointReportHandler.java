package jidoraku.lelexue.dataplatform;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.sun.net.httpserver.HttpHandler;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.Map;

/**
 * D-15 学情报告切片 1：只读 HTTP 出口。GET {@link #PATH}?userId=&amp;subject= ，返回该用户在某学科的知识点学情。
 * 仅供服务间内网调用，不写入任何表；参数缺失 400，非 GET 405，查询失败 503。
 */
public final class KnowledgePointReportHandler {

    public static final String PATH = "/api/data-platform/report/knowledge-points";

    private static final ObjectMapper MAPPER = new ObjectMapper();

    private final KnowledgePointReportQuery query;

    public KnowledgePointReportHandler(KnowledgePointReportQuery query) {
        this.query = query;
    }

    public HttpHandler httpHandler() {
        return ex -> {
            try (ex) {
                if (!"GET".equals(ex.getRequestMethod())) {
                    ex.sendResponseHeaders(405, -1);
                    return;
                }
                Map<String, String> params = parse(ex.getRequestURI().getRawQuery());
                int status = 200;
                byte[] out;
                try {
                    var rows = query.byUserAndSubject(params.get("userId"), params.get("subject"));
                    ObjectNode root = MAPPER.createObjectNode();
                    root.put("userId", params.get("userId"));
                    root.put("subject", params.get("subject"));
                    ArrayNode arr = root.putArray("knowledgePoints");
                    for (var r : rows) {
                        arr.addObject().put("knowledgePointId", r.knowledgePointId()).put("attempts", r.attempts())
                                .put("correct", r.correct()).put("highestLevel", r.highestLevel());
                    }
                    out = MAPPER.writeValueAsBytes(root);
                } catch (IllegalArgumentException bad) {
                    status = 400;
                    out = "{\"error\":\"bad_request\"}".getBytes(StandardCharsets.UTF_8);
                } catch (IllegalStateException fail) {
                    status = 503;
                    out = "{\"error\":\"unavailable\"}".getBytes(StandardCharsets.UTF_8);
                }
                ex.getResponseHeaders().add("Content-Type", "application/json");
                ex.sendResponseHeaders(status, out.length);
                ex.getResponseBody().write(out);
            }
        };
    }

    private static Map<String, String> parse(String raw) {
        Map<String, String> m = new HashMap<>();
        if (raw == null) return m;
        for (String kv : raw.split("&")) {
            int i = kv.indexOf('=');
            if (i <= 0) continue;
            m.put(URLDecoder.decode(kv.substring(0, i), StandardCharsets.UTF_8),
                    URLDecoder.decode(kv.substring(i + 1), StandardCharsets.UTF_8));
        }
        return m;
    }
}
