package jidoraku.lelexue.dataplatform;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sun.net.httpserver.HttpHandler;
import java.nio.charset.StandardCharsets;
import java.time.Instant;

/**
 * D-28 写入接收端的公共骨架：Bearer 令牌 → SessionVerifier → 请求体 userId 必须与令牌所属账号一致，再交给子类入库。
 * 顺序固定：先核对令牌（401），再解析（400），再比对身份（403），最后写入（失败 503）。
 */
abstract class AuthedJsonReceiver {

    static final ObjectMapper MAPPER = new ObjectMapper();
    static final int MAX_BODY_BYTES = 16384;

    private final SessionVerifier sessions;
    private ConsentGate consent = ConsentGate.ALLOW_ALL;

    AuthedJsonReceiver(SessionVerifier sessions) {
        this.sessions = sessions;
    }

    /** 装配撤回同意检查（D-34）；未装配时不检查。 */
    public final AuthedJsonReceiver withConsent(ConsentGate gate) {
        this.consent = gate;
        return this;
    }

    /** 解析并写入；格式错误抛 IllegalArgumentException，写入失败抛其他运行时异常。 */
    abstract ReceiveResult store(String userId, JsonNode body);

    public final ReceiveResult receive(String token, String json) {
        String owner;
        try {
            owner = token == null || token.isBlank() ? null : sessions.userIdOf(token).orElse(null);
        } catch (RuntimeException ex) {
            return ReceiveResult.RETRY;
        }
        if (owner == null) return ReceiveResult.UNAUTHORIZED;
        JsonNode n;
        String claimed;
        try {
            n = MAPPER.readTree(json);
            if (n == null || !n.isObject()) return ReceiveResult.REJECTED;
            claimed = text(n, "userId");
        } catch (Exception ex) {
            return ReceiveResult.REJECTED;
        }
        if (!owner.equals(claimed)) return ReceiveResult.FORBIDDEN;
        try {
            if (consent.isPersonalInfoWithdrawn(owner)) return ReceiveResult.CONSENT_WITHDRAWN;
            return store(owner, n);
        } catch (IllegalArgumentException bad) {
            return ReceiveResult.REJECTED;
        } catch (RuntimeException ex) {
            return ReceiveResult.RETRY;
        }
    }

    static String text(JsonNode n, String key) {
        JsonNode v = n.get(key);
        if (v == null || !v.isTextual() || v.asText().isBlank()) {
            throw new IllegalArgumentException(key + " 必须是非空字符串");
        }
        return v.asText();
    }

    static Instant instant(JsonNode n, String key) {
        try {
            return Instant.parse(text(n, key));
        } catch (java.time.format.DateTimeParseException ex) {
            throw new IllegalArgumentException(key + " 不是合法时间", ex);
        }
    }

    /** JDK HttpServer 处理器：只接受 POST，请求体上限 16 KB；令牌取自 Authorization: Bearer。 */
    public final HttpHandler httpHandler() {
        return ex -> {
            try (ex) {
                if (!"POST".equals(ex.getRequestMethod())) {
                    ex.sendResponseHeaders(405, -1);
                    return;
                }
                byte[] body = ex.getRequestBody().readNBytes(MAX_BODY_BYTES + 1);
                String auth = ex.getRequestHeaders().getFirst("Authorization");
                String token = auth != null && auth.regionMatches(true, 0, "Bearer ", 0, 7)
                        ? auth.substring(7).trim() : null;
                ReceiveResult r = body.length > MAX_BODY_BYTES ? ReceiveResult.REJECTED
                        : receive(token, new String(body, StandardCharsets.UTF_8));
                byte[] out = ("{\"outcome\":\"" + r.label + "\"}").getBytes(StandardCharsets.UTF_8);
                ex.getResponseHeaders().add("Content-Type", "application/json");
                ex.sendResponseHeaders(r.status, out.length);
                ex.getResponseBody().write(out);
            }
        };
    }
}
