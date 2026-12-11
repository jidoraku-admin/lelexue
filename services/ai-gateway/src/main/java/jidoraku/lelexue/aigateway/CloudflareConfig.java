package jidoraku.lelexue.aigateway;

import java.util.Map;

/**
 * Cloudflare Workers AI 配置。账号 ID、令牌、型号全部来自部署环境，不进代码常量（ai-gateway.md 第 5、7 节）。
 * toString 不含令牌。
 */
public record CloudflareConfig(String accountId, String apiToken, String textModel,
                               String baseUrl, int timeoutMs, String embedModel) {
    public static final String DEFAULT_BASE_URL = "https://api.cloudflare.com/client/v4";
    public static final int DEFAULT_TIMEOUT_MS = 30_000;

    public CloudflareConfig(String accountId, String apiToken, String textModel, String baseUrl, int timeoutMs) {
        this(accountId, apiToken, textModel, baseUrl, timeoutMs, null);
    }

    public CloudflareConfig {
        require(accountId, "CF_ACCOUNT_ID");
        require(apiToken, "CF_API_TOKEN");
        require(textModel, "AI_GATEWAY_TEXT_MODEL");
        baseUrl = (baseUrl == null || baseUrl.isBlank()) ? DEFAULT_BASE_URL : baseUrl;
        timeoutMs = timeoutMs <= 0 ? DEFAULT_TIMEOUT_MS : timeoutMs;
    }

    /** 从环境变量表加载；缺少必填项抛 IllegalArgumentException（只含变量名，不含值）。 */
    public static CloudflareConfig fromEnv(Map<String, String> env) {
        String t = env.get("AI_GATEWAY_TIMEOUT_MS");
        int timeout = (t == null || t.isBlank()) ? 0 : Integer.parseInt(t.trim());
        return new CloudflareConfig(env.get("CF_ACCOUNT_ID"), env.get("CF_API_TOKEN"),
            env.get("AI_GATEWAY_TEXT_MODEL"), env.get("CF_API_BASE_URL"), timeout,
            env.get("AI_GATEWAY_EMBED_MODEL"));
    }

    private static void require(String v, String name) {
        if (v == null || v.isBlank()) {
            throw new IllegalArgumentException("missing config: " + name);
        }
    }

    @Override
    public String toString() {
        return "CloudflareConfig[model=" + textModel + ", baseUrl=" + baseUrl + ", timeoutMs=" + timeoutMs + "]";
    }
}
