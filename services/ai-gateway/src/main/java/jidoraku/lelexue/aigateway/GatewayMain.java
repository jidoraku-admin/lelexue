package jidoraku.lelexue.aigateway;

import java.io.IOException;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.time.Clock;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * 网关启动入口（ai-gateway.md 第 9 节）。全部配置来自环境变量：
 * AI_GATEWAY_BIND_HOST（必填，内网地址；拒绝通配地址，不提供公网入口）、AI_GATEWAY_PORT（默认 8080）、
 * AI_GATEWAY_RATE_LIMIT（默认 30）、AI_GATEWAY_RATE_WINDOW_MS（默认 60000）、
 * AI_GATEWAY_TOKENS（必填，subject:token 逗号分隔），以及后端变量（见 contentBackend）。
 * 审计只输出元数据到标准输出，不含请求内容与令牌。
 */
public final class GatewayMain {
    private GatewayMain() {}

    public static GatewayHttpServer build(Map<String, String> env, Clock clock) throws IOException {
        String host = req(env, "AI_GATEWAY_BIND_HOST");
        InetAddress addr = InetAddress.getByName(host);
        if (addr.isAnyLocalAddress()) {
            throw new IllegalArgumentException("AI_GATEWAY_BIND_HOST must be an internal address, not wildcard");
        }
        int port = intOr(env, "AI_GATEWAY_PORT", 8080);
        int limit = intOr(env, "AI_GATEWAY_RATE_LIMIT", 30);
        long window = intOr(env, "AI_GATEWAY_RATE_WINDOW_MS", 60_000);
        var auth = new ServiceTokenAuthenticator(parseTokens(req(env, "AI_GATEWAY_TOKENS")), clock);
        ModelBackend cloud = contentBackend(env);
        AuditLog audit = e -> System.out.println("audit subject=" + e.subject() + " purpose=" + e.purpose()
            + " route=" + e.route() + " status=" + e.status() + " ms=" + e.elapsedMs()
            + " hits=" + e.hitFieldNames());
        var gw = new AiGateway(StudentDataDetector.withDefaults(), new RateLimiter(limit, window, clock),
            cloud, null, audit, clock);
        return new GatewayHttpServer(gw, auth, new InetSocketAddress(addr, port));
    }

    /**
     * 不含学生数据的内容通道用哪家后端，全部由环境变量决定（决定 0076 第 9 条）：
     * 只配 Cloudflare（CF_*）或只配 OpenAI 兼容服务（AI_COMPAT_*，如私有 AI 库）时用配置的那家；
     * 两家都配时 AI_GATEWAY_PRIMARY 指定主后端（cloudflare 默认，或 compat），另一家作备用。
     * 学生数据用的 private 通道不在这里配置，仍为 NOT_AVAILABLE。
     */
    static ModelBackend contentBackend(Map<String, String> env) {
        boolean compat = has(env, "AI_COMPAT_BASE_URL");
        if (!compat) {
            return new CloudflareBackend(CloudflareConfig.fromEnv(env));
        }
        ModelBackend compatBackend = new OpenAiCompatBackend(OpenAiCompatConfig.fromEnv(env));
        if (!has(env, "CF_ACCOUNT_ID") || !has(env, "CF_API_TOKEN")) {
            return compatBackend;
        }
        ModelBackend cloudflare = new CloudflareBackend(CloudflareConfig.fromEnv(env));
        String primary = has(env, "AI_GATEWAY_PRIMARY") ? env.get("AI_GATEWAY_PRIMARY").trim() : "cloudflare";
        return switch (primary) {
            case "cloudflare" -> new FallbackBackend(cloudflare, compatBackend, GatewayMain::logFallback);
            case "compat" -> new FallbackBackend(compatBackend, cloudflare, GatewayMain::logFallback);
            default -> throw new IllegalArgumentException("AI_GATEWAY_PRIMARY must be cloudflare or compat");
        };
    }

    private static void logFallback(String reason) {
        System.out.println("backend fallback reason=" + reason);
    }

    /** 解析 subject:token 列表；格式错误抛 IllegalArgumentException（不回显令牌）。 */
    static List<ServiceTokenAuthenticator.ServiceToken> parseTokens(String spec) {
        List<ServiceTokenAuthenticator.ServiceToken> out = new ArrayList<>();
        for (String part : spec.split(",")) {
            if (part.isBlank()) {
                continue;
            }
            int i = part.indexOf(':');
            if (i <= 0 || i == part.length() - 1) {
                throw new IllegalArgumentException("invalid AI_GATEWAY_TOKENS entry");
            }
            out.add(new ServiceTokenAuthenticator.ServiceToken(
                part.substring(0, i).trim(), part.substring(i + 1).trim(), null));
        }
        if (out.isEmpty()) {
            throw new IllegalArgumentException("AI_GATEWAY_TOKENS is empty");
        }
        return out;
    }

    private static boolean has(Map<String, String> env, String k) {
        String v = env.get(k);
        return v != null && !v.isBlank();
    }

    private static String req(Map<String, String> env, String k) {
        String v = env.get(k);
        if (v == null || v.isBlank()) {
            throw new IllegalArgumentException("missing config: " + k);
        }
        return v;
    }

    private static int intOr(Map<String, String> env, String k, int d) {
        String v = env.get(k);
        return (v == null || v.isBlank()) ? d : Integer.parseInt(v.trim());
    }

    public static void main(String[] args) throws IOException {
        GatewayHttpServer s = build(System.getenv(), Clock.systemUTC());
        s.start();
        System.out.println("ai-gateway listening on port " + s.port());
    }
}
