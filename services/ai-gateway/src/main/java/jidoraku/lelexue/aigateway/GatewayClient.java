package jidoraku.lelexue.aigateway;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ObjectNode;
import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * 各科调用网关的内网客户端（S-25-c）：封装 POST /v1/complete、/v1/embed、/v1/retrieve，
 * 返回与网关一致的结果类型。服务令牌只放在 Authorization 头，不写入日志与异常信息。
 * 200/422/429/503 解析为结果（状态由 status 字段表示）；401/400 等协议错误抛 GatewayClientException。
 */
public final class GatewayClient {
    private static final ObjectMapper JSON = new ObjectMapper();

    private final HttpClient http;
    private final URI base;
    private final String token;
    private final Duration timeout;

    public GatewayClient(URI base, String token, Duration timeout) {
        if (base == null || token == null || token.isBlank()) {
            throw new IllegalArgumentException("base and token required");
        }
        this.base = base;
        this.token = token;
        this.timeout = timeout == null ? Duration.ofSeconds(30) : timeout;
        this.http = HttpClient.newBuilder().connectTimeout(this.timeout).build();
    }

    public GatewayResult complete(GatewayRequest req) {
        JsonNode n = post("/v1/complete", requestBody(req));
        return new GatewayResult(status(n), route(n),
            n.hasNonNull("text") ? n.get("text").asText() : null, strings(n, "rejectedFields"));
    }

    public EmbedResult embed(GatewayRequest req) {
        JsonNode n = post("/v1/embed", requestBody(req));
        List<List<Double>> vectors = new ArrayList<>();
        if (n.hasNonNull("vectors")) {
            n.get("vectors").forEach(v -> {
                List<Double> row = new ArrayList<>();
                v.forEach(x -> row.add(x.asDouble()));
                vectors.add(row);
            });
        }
        return new EmbedResult(status(n), route(n), vectors, strings(n, "rejectedFields"));
    }

    public RetrieveResult retrieve(String subject, String query, Map<String, String> filter, int topK) {
        ObjectNode b = JSON.createObjectNode().put("subject", subject).put("query", query).put("topK", topK);
        if (filter != null && !filter.isEmpty()) {
            b.set("filter", JSON.valueToTree(filter));
        }
        JsonNode n = post("/v1/retrieve", b);
        List<Chunk> chunks = new ArrayList<>();
        if (n.hasNonNull("chunks")) {
            n.get("chunks").forEach(c -> {
                Map<String, String> meta = new HashMap<>();
                if (c.hasNonNull("meta")) {
                    c.get("meta").fields().forEachRemaining(e -> meta.put(e.getKey(), e.getValue().asText()));
                }
                chunks.add(new Chunk(c.path("id").asText(null), c.path("text").asText(null), meta,
                    c.path("score").asDouble()));
            });
        }
        return new RetrieveResult(status(n), route(n), chunks, strings(n, "rejectedFields"));
    }

    private static ObjectNode requestBody(GatewayRequest r) {
        ObjectNode b = JSON.createObjectNode();
        b.put("subject", r.subject());
        b.put("purpose", r.purpose().name().toLowerCase());
        if (r.userId() != null) {
            b.put("userId", r.userId());
        }
        b.set("fieldNames", JSON.valueToTree(r.fieldNames()));
        b.set("texts", JSON.valueToTree(r.texts()));
        b.set("variables", JSON.valueToTree(r.variables()));
        return b;
    }

    private JsonNode post(String path, JsonNode body) {
        try {
            HttpRequest req = HttpRequest.newBuilder(base.resolve(path)).timeout(timeout)
                .header("Authorization", "Bearer " + token)
                .header("Content-Type", "application/json; charset=utf-8")
                .POST(HttpRequest.BodyPublishers.ofString(JSON.writeValueAsString(body)))
                .build();
            HttpResponse<String> resp = http.send(req, HttpResponse.BodyHandlers.ofString());
            int code = resp.statusCode();
            if (code == 200 || code == 422 || code == 429 || code == 503) {
                return JSON.readTree(resp.body());
            }
            throw new GatewayClientException(code, "gateway returned HTTP " + code);
        } catch (IOException e) {
            throw new GatewayClientException(-1, "gateway io error: " + e.getClass().getSimpleName());
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new GatewayClientException(-1, "interrupted");
        }
    }

    private static Status status(JsonNode n) { return Status.valueOf(n.path("status").asText()); }

    private static Route route(JsonNode n) { return Route.valueOf(n.path("route").asText("NONE")); }

    private static List<String> strings(JsonNode n, String k) {
        List<String> out = new ArrayList<>();
        if (n.hasNonNull(k)) {
            n.get(k).forEach(x -> out.add(x.asText()));
        }
        return out;
    }

    /** 协议级错误（401 鉴权失败、400 请求无效、网络错误）；消息不含令牌与请求内容。 */
    public static final class GatewayClientException extends RuntimeException {
        private final int httpStatus;

        public GatewayClientException(int httpStatus, String message) {
            super(message);
            this.httpStatus = httpStatus;
        }

        public int httpStatus() { return httpStatus; }
    }
}
