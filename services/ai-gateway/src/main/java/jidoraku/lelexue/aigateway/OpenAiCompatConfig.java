package jidoraku.lelexue.aigateway;

import java.util.Map;

/**
 * 通用 OpenAI 兼容后端配置（决定 0076 修订第 6 条）。地址、型号、密钥全部来自部署环境，不进代码常量。
 * baseUrl 指向 OpenAI 兼容根（含 /v1 之类前缀），如 Cloudflare 的 .../ai/v1 或 Ollama 的 http://host:11434/v1。
 * apiKey 可空（Ollama 等无需密钥的服务）。toString 不含密钥。
 * stream 为 true 时对话走流式接收（AI_COMPAT_STREAM）：经外网通道的私有库约 100 秒无数据会断开，长回答须开启。
 * 超时用 AI_COMPAT_TIMEOUT_MS（私有库冷启动约 1 分钟，需放宽），未填时沿用 AI_GATEWAY_TIMEOUT_MS。
 */
public record OpenAiCompatConfig(String baseUrl, String apiKey, String textModel,
                                 String embedModel, int timeoutMs, boolean stream) {
    public static final int DEFAULT_TIMEOUT_MS = 30_000;

    public OpenAiCompatConfig(String baseUrl, String apiKey, String textModel, String embedModel, int timeoutMs) {
        this(baseUrl, apiKey, textModel, embedModel, timeoutMs, false);
    }

    public OpenAiCompatConfig {
        if (baseUrl == null || baseUrl.isBlank()) {
            throw new IllegalArgumentException("missing config: AI_COMPAT_BASE_URL");
        }
        if (textModel == null || textModel.isBlank()) {
            throw new IllegalArgumentException("missing config: AI_COMPAT_TEXT_MODEL");
        }
        baseUrl = baseUrl.trim().replaceAll("/+$", "");
        timeoutMs = timeoutMs <= 0 ? DEFAULT_TIMEOUT_MS : timeoutMs;
    }

    public static OpenAiCompatConfig fromEnv(Map<String, String> env) {
        String t = env.get("AI_COMPAT_TIMEOUT_MS");
        if (t == null || t.isBlank()) {
            t = env.get("AI_GATEWAY_TIMEOUT_MS");
        }
        int timeout = (t == null || t.isBlank()) ? 0 : Integer.parseInt(t.trim());
        return new OpenAiCompatConfig(env.get("AI_COMPAT_BASE_URL"), env.get("AI_COMPAT_API_KEY"),
            env.get("AI_COMPAT_TEXT_MODEL"), env.get("AI_COMPAT_EMBED_MODEL"), timeout,
            "true".equalsIgnoreCase(env.getOrDefault("AI_COMPAT_STREAM", "").trim()));
    }

    @Override
    public String toString() {
        return "OpenAiCompatConfig[baseUrl=" + baseUrl + ", textModel=" + textModel
            + ", embedModel=" + embedModel + ", timeoutMs=" + timeoutMs + ", stream=" + stream + "]";
    }
}
