package jidoraku.lelexue.dataplatform;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sun.net.httpserver.HttpHandler;
import java.io.IOException;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Clock;
import java.util.HashSet;
import java.util.Map;
import java.util.Set;
import java.util.regex.Pattern;
import java.util.stream.Stream;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

/**
 * 讲解片播放地址签名（D-36）：GET /api/v1/films/signed-url?path=ma/xxx.mp4。
 *
 * <p>只接受片子清单里出现的相对路径；密钥、有效期、域名只来自环境变量
 * LELEXUE_FILM_SIGN_SECRET、LELEXUE_FILM_SIGN_TTL_SECONDS（缺省 3600）、LELEXUE_FILM_PUBLIC_BASE，
 * 清单目录来自 LELEXUE_FILM_MANIFEST_DIR（缺省 docs/data）。日志不输出密钥与带签名地址。
 *
 * <p>签名拼法【待对齐】：私有库说明未到位前占位为 hex(HMAC-SHA256(secret, path + "\n" + exp))，
 * 见 docs/architecture/film-url-signing.md。
 */
public final class FilmUrlSigner {
    public static final String PATH = "/api/v1/films/signed-url";
    private static final Pattern REL = Pattern.compile("^[A-Za-z0-9][A-Za-z0-9._/-]*\\.(mp4|vtt)$");
    private static final ObjectMapper JSON = new ObjectMapper();

    private final Set<String> allowed;
    private final String secret;
    private final long ttlSeconds;
    private final String publicBase;
    private final Clock clock;

    public FilmUrlSigner(Set<String> allowed, String secret, long ttlSeconds, String publicBase, Clock clock) {
        this.allowed = Set.copyOf(allowed);
        this.secret = secret == null ? "" : secret;
        this.ttlSeconds = ttlSeconds;
        this.publicBase = publicBase == null ? "" : publicBase.replaceAll("/+$", "");
        this.clock = clock;
    }

    public static FilmUrlSigner fromEnv(Map<String, String> env, Clock clock) throws IOException {
        String dir = env.getOrDefault("LELEXUE_FILM_MANIFEST_DIR", "docs/data");
        long ttl = 3600;
        String t = env.get("LELEXUE_FILM_SIGN_TTL_SECONDS");
        if (t != null && !t.isBlank()) {
            try {
                ttl = Long.parseLong(t.trim());
            } catch (NumberFormatException e) {
                throw new IllegalArgumentException("invalid config: LELEXUE_FILM_SIGN_TTL_SECONDS");
            }
            if (ttl <= 0) {
                throw new IllegalArgumentException("invalid config: LELEXUE_FILM_SIGN_TTL_SECONDS");
            }
        }
        return new FilmUrlSigner(loadAllowed(Path.of(dir)), env.getOrDefault("LELEXUE_FILM_SIGN_SECRET", "").trim(),
                ttl, env.getOrDefault("LELEXUE_FILM_PUBLIC_BASE", "").trim(), clock);
    }

    /** 递归读清单目录下 *film-manifest.json / film_manifest.json，收集形如 ma/xxx.mp4|vtt 的字符串值。 */
    static Set<String> loadAllowed(Path dir) throws IOException {
        Set<String> out = new HashSet<>();
        if (!Files.isDirectory(dir)) {
            return out;
        }
        try (Stream<Path> s = Files.walk(dir)) {
            for (Path p : (Iterable<Path>) s.filter(f -> {
                String n = f.getFileName().toString();
                return n.endsWith("film-manifest.json") || n.endsWith("film_manifest.json");
            })::iterator) {
                collect(JSON.readTree(Files.readAllBytes(p)), out);
            }
        }
        return out;
    }

    private static void collect(JsonNode n, Set<String> out) {
        if (n.isTextual()) {
            String v = n.asText();
            if (isSafePath(v)) {
                out.add(v);
            }
        } else {
            n.forEach(c -> collect(c, out));
        }
    }

    static boolean isSafePath(String v) {
        return v != null && v.length() <= 200 && REL.matcher(v).matches() && !v.contains("..")
                && !v.contains("//") && v.contains("/");
    }

    /** 返回结果：status 200 时 body 为 JSON。 */
    public record Result(int status, String body) {}

    public Result sign(String path) {
        if (path == null || !isSafePath(path) || !allowed.contains(path)) {
            return new Result(404, "{\"error\":\"not_found\"}");
        }
        if (secret.isEmpty() || publicBase.isEmpty()) {
            return new Result(503, "{\"error\":\"signing_unavailable\"}");
        }
        long exp = clock.instant().getEpochSecond() + ttlSeconds;
        String url = publicBase + "/" + path + "?exp=" + exp + "&sig=" + signature(secret, path, exp);
        return new Result(200, "{\"url\":\"" + url + "\",\"expiresAt\":" + exp + "}");
    }

    /** 占位拼法（待与私有库说明对齐）。 */
    static String signature(String secret, String path, long exp) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
            byte[] h = mac.doFinal((path + "\n" + exp).getBytes(StandardCharsets.UTF_8));
            StringBuilder sb = new StringBuilder();
            for (byte b : h) {
                sb.append(String.format("%02x", b));
            }
            return sb.toString();
        } catch (java.security.GeneralSecurityException e) {
            throw new IllegalStateException(e);
        }
    }

    public HttpHandler httpHandler() {
        return ex -> {
            try (ex) {
                Result r;
                if (!"GET".equals(ex.getRequestMethod())) {
                    r = new Result(405, "{\"error\":\"method_not_allowed\"}");
                } else {
                    r = sign(queryParam(ex.getRequestURI().getRawQuery(), "path"));
                }
                byte[] b = r.body().getBytes(StandardCharsets.UTF_8);
                ex.getResponseHeaders().set("Content-Type", "application/json; charset=utf-8");
                ex.getResponseHeaders().set("Cache-Control", "no-store");
                ex.sendResponseHeaders(r.status(), b.length);
                ex.getResponseBody().write(b);
            }
        };
    }

    private static String queryParam(String raw, String key) {
        if (raw == null) {
            return null;
        }
        for (String kv : raw.split("&")) {
            int i = kv.indexOf('=');
            if (i > 0 && kv.substring(0, i).equals(key)) {
                return URLDecoder.decode(kv.substring(i + 1), StandardCharsets.UTF_8);
            }
        }
        return null;
    }
}
