package jidoraku.lelexue.dataplatform;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sun.net.httpserver.HttpHandler;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * 埋点接收入口（D-22）：解析英语上报端的 JSON 载荷（eventId、userId、subject、type、occurredAt、unitCode、props），
 * 调用 {@link JdbcAnalyticsIngest} 去重入库。结果与英语 UploadOutcome 对应：
 * 200 首次入库、200 重复、400 永久拒绝（不要重试）、503 暂时失败（保留队列重试）。
 */
public final class AnalyticsReceiver {

    public enum Outcome {
        ACCEPTED(200, "accepted"), DUPLICATE(200, "duplicate"), REJECTED(400, "rejected"),
        /** D-34：该学生已撤回 personal-info 同意，埋点不入库；客户端应清空队列、不重试。 */
        CONSENT_WITHDRAWN(403, "consent_withdrawn"), RETRY(503, "retry");

        public final int status;
        public final String label;

        Outcome(int status, String label) {
            this.status = status;
            this.label = label;
        }
    }

    /** 对外约定路径，与英语 HttpAnalyticsTransport.analyticsIngestPath 一致。 */
    public static final String INGEST_PATH = "/api/data-platform/analytics/events";

    private static final ObjectMapper MAPPER = new ObjectMapper();
    private static final int MAX_BODY_BYTES = 8192;

    private final JdbcAnalyticsIngest ingest;
    private ConsentGate consent = ConsentGate.ALLOW_ALL;

    public AnalyticsReceiver(JdbcAnalyticsIngest ingest) {
        this.ingest = ingest;
    }

    /** 装配撤回同意检查（D-34）；未装配时不检查。 */
    public AnalyticsReceiver withConsent(ConsentGate gate) {
        this.consent = gate;
        return this;
    }

    public Outcome receive(String json) {
        AnalyticsEvent event;
        try {
            event = parse(json);
        } catch (RuntimeException | IOException ex) {
            return Outcome.REJECTED;
        }
        try {
            if (consent.isPersonalInfoWithdrawn(event.userId())) return Outcome.CONSENT_WITHDRAWN;
            return ingest.ingest(event) ? Outcome.ACCEPTED : Outcome.DUPLICATE;
        } catch (RuntimeException ex) {
            return Outcome.RETRY;
        }
    }

    static AnalyticsEvent parse(String json) throws IOException {
        JsonNode n = MAPPER.readTree(json);
        if (n == null || !n.isObject()) throw new IllegalArgumentException("载荷必须是 JSON 对象");
        Map<String, Object> props = new LinkedHashMap<>();
        JsonNode p = n.get("props");
        if (p != null && !p.isNull()) {
            if (!p.isObject()) throw new IllegalArgumentException("props 必须是对象");
            for (var it = p.fields(); it.hasNext(); ) {
                var f = it.next();
                JsonNode v = f.getValue();
                if (v.isTextual()) props.put(f.getKey(), v.asText());
                else if (v.isBoolean()) props.put(f.getKey(), v.asBoolean());
                else if (v.isIntegralNumber()) props.put(f.getKey(), v.asLong());
                else if (v.isNumber()) props.put(f.getKey(), v.asDouble());
                else throw new IllegalArgumentException("埋点属性值类型不支持：" + f.getKey());
            }
        }
        return new AnalyticsEvent(text(n, "eventId"), text(n, "userId"), text(n, "subject"),
                text(n, "type"), n.hasNonNull("unitCode") ? text(n, "unitCode") : null, props,
                Instant.parse(text(n, "occurredAt")));
    }

    private static String text(JsonNode n, String key) {
        JsonNode v = n.get(key);
        if (v == null || !v.isTextual()) throw new IllegalArgumentException(key + " 必须是字符串");
        return v.asText();
    }

    /** JDK HttpServer 处理器：只接受 POST，请求体上限 8 KB。 */
    public HttpHandler httpHandler() {
        return ex -> {
            try (ex) {
                if (!"POST".equals(ex.getRequestMethod())) {
                    ex.sendResponseHeaders(405, -1);
                    return;
                }
                byte[] body = ex.getRequestBody().readNBytes(MAX_BODY_BYTES + 1);
                Outcome o = body.length > MAX_BODY_BYTES ? Outcome.REJECTED
                        : receive(new String(body, StandardCharsets.UTF_8));
                byte[] out = ("{\"outcome\":\"" + o.label + "\"}").getBytes(StandardCharsets.UTF_8);
                ex.getResponseHeaders().add("Content-Type", "application/json");
                ex.sendResponseHeaders(o.status, out.length);
                ex.getResponseBody().write(out);
            }
        };
    }
}
