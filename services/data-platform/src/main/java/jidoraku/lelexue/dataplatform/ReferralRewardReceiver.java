package jidoraku.lelexue.dataplatform;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sun.net.httpserver.HttpHandler;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.time.Instant;

/**
 * 推荐奖励接收入口（D-17）：接 S-24-c 的 ReferralRewardPublisher 传输。
 * 载荷字段：eventId、referrerId、refereeId、trigger、kind、amount、occurredAt（UTC ISO-8601）。
 * 状态码与埋点接收一致：200 入库或重复，400 永久拒绝，503 暂时失败可重投。
 * 上线开关须法务复核后打开：enabled=false 时一律 503，发布端保留重试，不丢事件。
 */
public final class ReferralRewardReceiver {

    public static final String INGEST_PATH = "/api/data-platform/referral/rewards";

    private static final ObjectMapper MAPPER = new ObjectMapper();
    private static final int MAX_BODY_BYTES = 4096;

    private final JdbcReferralRewardIngest ingest;
    private final boolean enabled;

    public ReferralRewardReceiver(JdbcReferralRewardIngest ingest, boolean enabled) {
        this.ingest = ingest;
        this.enabled = enabled;
    }

    public AnalyticsReceiver.Outcome receive(String json) {
        if (!enabled) return AnalyticsReceiver.Outcome.RETRY;
        ReferralRewardedEvent event;
        try {
            event = parse(json);
        } catch (RuntimeException | IOException ex) {
            return AnalyticsReceiver.Outcome.REJECTED;
        }
        try {
            return ingest.ingest(event) ? AnalyticsReceiver.Outcome.ACCEPTED : AnalyticsReceiver.Outcome.DUPLICATE;
        } catch (RuntimeException ex) {
            return AnalyticsReceiver.Outcome.RETRY;
        }
    }

    static ReferralRewardedEvent parse(String json) throws IOException {
        JsonNode n = MAPPER.readTree(json);
        if (n == null || !n.isObject()) throw new IllegalArgumentException("载荷必须是 JSON 对象");
        JsonNode amount = n.get("amount");
        if (amount == null || !amount.isIntegralNumber() || !amount.canConvertToInt()) {
            throw new IllegalArgumentException("amount 必须是整数");
        }
        return new ReferralRewardedEvent(text(n, "eventId"), text(n, "referrerId"), text(n, "refereeId"),
                text(n, "trigger"), text(n, "kind"), amount.asInt(), Instant.parse(text(n, "occurredAt")));
    }

    private static String text(JsonNode n, String key) {
        JsonNode v = n.get(key);
        if (v == null || !v.isTextual()) throw new IllegalArgumentException(key + " 必须是字符串");
        return v.asText();
    }

    public HttpHandler httpHandler() {
        return ex -> {
            try (ex) {
                if (!"POST".equals(ex.getRequestMethod())) {
                    ex.sendResponseHeaders(405, -1);
                    return;
                }
                byte[] body = ex.getRequestBody().readNBytes(MAX_BODY_BYTES + 1);
                AnalyticsReceiver.Outcome o = body.length > MAX_BODY_BYTES ? AnalyticsReceiver.Outcome.REJECTED
                        : receive(new String(body, StandardCharsets.UTF_8));
                byte[] out = ("{\"outcome\":\"" + o.label + "\"}").getBytes(StandardCharsets.UTF_8);
                ex.getResponseHeaders().add("Content-Type", "application/json");
                ex.sendResponseHeaders(o.status, out.length);
                ex.getResponseBody().write(out);
            }
        };
    }
}
