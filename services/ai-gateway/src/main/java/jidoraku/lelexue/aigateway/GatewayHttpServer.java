package jidoraku.lelexue.aigateway;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.net.InetSocketAddress;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * 网关内网 HTTP 入口（ai-gateway.md 第 9 节）：POST /v1/complete 与 POST /v1/embed（仅 embed_content 用途），
 * 请求头 Authorization: Bearer 服务令牌，令牌须与请求 subject 匹配。
 * 只绑定调用方给定的内网地址，不提供公网入口；不记录请求内容与令牌。
 * 状态码：OK 200、REJECTED 422、RATE_LIMITED 429、DEGRADED/NOT_AVAILABLE 503、鉴权失败 401、请求无效 400。
 */
public final class GatewayHttpServer {
    private static final int MAX_BODY = 256 * 1024;
    private static final ObjectMapper JSON = new ObjectMapper();

    private final AiGateway gateway;
    private final ServiceTokenAuthenticator auth;
    private final HttpServer server;

    public GatewayHttpServer(AiGateway gateway, ServiceTokenAuthenticator auth, InetSocketAddress bind)
            throws IOException {
        this.gateway = gateway;
        this.auth = auth;
        this.server = HttpServer.create(bind, 0);
        server.createContext("/v1/complete", ex -> handle(ex, false));
        server.createContext("/v1/embed", ex -> handle(ex, true));
        server.createContext("/v1/retrieve", this::handleRetrieve);
    }

    /** POST /v1/retrieve：{subject, query, filter?, topK?}；只在 subject 的索引内检索，topK 限 1 至 20。 */
    private void handleRetrieve(HttpExchange ex) throws IOException {
        try (ex) {
            if (!"POST".equals(ex.getRequestMethod())) {
                reply(ex, 405, error("method-not-allowed"));
                return;
            }
            byte[] raw = ex.getRequestBody().readNBytes(MAX_BODY + 1);
            if (raw.length > MAX_BODY) {
                reply(ex, 413, error("body-too-large"));
                return;
            }
            String subject;
            String query;
            Map<String, String> filter = new HashMap<>();
            int topK;
            try {
                JsonNode n = JSON.readTree(raw);
                subject = text(n, "subject");
                query = text(n, "query");
                if (subject == null || subject.isBlank() || query == null || query.isBlank()) {
                    throw new IllegalArgumentException("missing field");
                }
                if (n.hasNonNull("filter")) {
                    n.get("filter").fields().forEachRemaining(e -> filter.put(e.getKey(), e.getValue().asText()));
                }
                topK = Math.max(1, Math.min(n.hasNonNull("topK") ? n.get("topK").asInt(5) : 5, 20));
            } catch (IOException | RuntimeException e) {
                reply(ex, 400, error("bad-request"));
                return;
            }
            if (!auth.authorize(bearer(ex.getRequestHeaders().getFirst("Authorization")), subject)) {
                reply(ex, 401, error("unauthorized"));
                return;
            }
            RetrieveResult r = gateway.retrieve(subject, query, filter, topK);
            ObjectNode out = JSON.createObjectNode();
            out.put("status", r.status().name());
            out.put("route", r.route().name());
            out.set("chunks", JSON.valueToTree(r.chunks()));
            out.set("rejectedFields", JSON.valueToTree(r.rejectedFields()));
            reply(ex, code(r.status()), out);
        }
    }

    public void start() { server.start(); }

    public void stop() { server.stop(0); }

    public int port() { return server.getAddress().getPort(); }

    private void handle(HttpExchange ex, boolean embed) throws IOException {
        try (ex) {
            if (!"POST".equals(ex.getRequestMethod())) {
                reply(ex, 405, error("method-not-allowed"));
                return;
            }
            byte[] raw = ex.getRequestBody().readNBytes(MAX_BODY + 1);
            if (raw.length > MAX_BODY) {
                reply(ex, 413, error("body-too-large"));
                return;
            }
            GatewayRequest req;
            try {
                req = parse(JSON.readTree(raw));
            } catch (IOException | RuntimeException e) {
                reply(ex, 400, error("bad-request"));
                return;
            }
            if (!auth.authorize(bearer(ex.getRequestHeaders().getFirst("Authorization")), req.subject())) {
                reply(ex, 401, error("unauthorized"));
                return;
            }
            ObjectNode out = JSON.createObjectNode();
            Status status;
            if (embed) {
                EmbedResult r = gateway.embed(req);
                status = r.status();
                out.put("status", status.name());
                out.put("route", r.route().name());
                out.set("vectors", JSON.valueToTree(r.vectors()));
                out.set("rejectedFields", JSON.valueToTree(r.rejectedFields()));
            } else {
                GatewayResult r = gateway.complete(req);
                status = r.status();
                out.put("status", status.name());
                out.put("route", r.route().name());
                if (r.text() != null) {
                    out.put("text", r.text());
                }
                out.set("rejectedFields", JSON.valueToTree(r.rejectedFields()));
            }
            reply(ex, code(status), out);
        }
    }

    private static int code(Status s) {
        return switch (s) {
            case OK -> 200;
            case REJECTED -> 422;
            case RATE_LIMITED -> 429;
            case DEGRADED, NOT_AVAILABLE -> 503;
        };
    }

    private static String bearer(String header) {
        if (header == null || !header.regionMatches(true, 0, "Bearer ", 0, 7)) {
            return null;
        }
        return header.substring(7).trim();
    }

    private static GatewayRequest parse(JsonNode n) {
        String subject = text(n, "subject");
        String purposeName = text(n, "purpose");
        if (subject == null || subject.isBlank() || purposeName == null) {
            throw new IllegalArgumentException("missing field");
        }
        Purpose purpose = Purpose.valueOf(purposeName.toUpperCase());
        Map<String, String> vars = new HashMap<>();
        if (n.hasNonNull("variables")) {
            n.get("variables").fields().forEachRemaining(e -> vars.put(e.getKey(), e.getValue().asText()));
        }
        return new GatewayRequest(subject, purpose, text(n, "userId"),
            strings(n, "fieldNames"), strings(n, "texts"), vars);
    }

    private static String text(JsonNode n, String k) {
        return n.hasNonNull(k) ? n.get(k).asText() : null;
    }

    private static List<String> strings(JsonNode n, String k) {
        List<String> out = new ArrayList<>();
        if (n.hasNonNull(k)) {
            n.get(k).forEach(x -> out.add(x.asText()));
        }
        return out;
    }

    private static ObjectNode error(String code) {
        return JSON.createObjectNode().put("error", code);
    }

    private static void reply(HttpExchange ex, int status, JsonNode body) throws IOException {
        byte[] out = JSON.writeValueAsBytes(body);
        ex.getResponseHeaders().set("Content-Type", "application/json; charset=utf-8");
        ex.sendResponseHeaders(status, out.length);
        ex.getResponseBody().write(out);
    }
}
