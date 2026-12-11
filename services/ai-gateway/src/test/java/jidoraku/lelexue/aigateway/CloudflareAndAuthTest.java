package jidoraku.lelexue.aigateway;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.sun.net.httpserver.HttpServer;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Map;
import java.util.concurrent.atomic.AtomicReference;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class CloudflareAndAuthTest {
    private HttpServer server;
    private final AtomicReference<String> path = new AtomicReference<>();
    private final AtomicReference<String> auth = new AtomicReference<>();
    private final AtomicReference<String> body = new AtomicReference<>();
    private volatile int status = 200;
    private volatile String reply = "{\"success\":true,\"result\":{\"response\":\"你好\"}}";

    @BeforeEach
    void start() throws Exception {
        server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext("/", ex -> {
            path.set(ex.getRequestURI().getPath());
            auth.set(ex.getRequestHeaders().getFirst("Authorization"));
            body.set(new String(ex.getRequestBody().readAllBytes(), StandardCharsets.UTF_8));
            byte[] out = reply.getBytes(StandardCharsets.UTF_8);
            ex.sendResponseHeaders(status, out.length);
            ex.getResponseBody().write(out);
            ex.close();
        });
        server.start();
    }

    @AfterEach
    void stop() { server.stop(0); }

    private CloudflareBackend backend() {
        var cfg = new CloudflareConfig("acct1", "secret-token", "@cf/test/model",
            "http://127.0.0.1:" + server.getAddress().getPort(), 2000);
        return new CloudflareBackend(cfg);
    }

    private GatewayRequest req(List<String> texts) {
        return new GatewayRequest("english", Purpose.ITEM_GEN, null, List.of("stem"), texts, Map.of());
    }

    @Test
    void callsWorkersAiWithBearerAndParsesResponse() throws Exception {
        assertEquals("你好", backend().complete(req(List.of("apple 的中文意思"))));
        assertEquals("/accounts/acct1/ai/run/@cf/test/model", path.get());
        assertEquals("Bearer secret-token", auth.get());
        assertTrue(body.get().contains("apple"));
    }

    @Test
    void nonSuccessMapsToUnavailableWithoutLeakingSecrets() {
        status = 500;
        var e = assertThrows(ModelBackend.BackendUnavailableException.class,
            () -> backend().complete(req(List.of("x"))));
        assertFalse(e.getMessage().contains("secret-token"));
        reply = "{\"success\":false}";
        status = 200;
        assertThrows(ModelBackend.BackendUnavailableException.class, () -> backend().complete(req(List.of("x"))));
        reply = "not json";
        assertThrows(ModelBackend.BackendUnavailableException.class, () -> backend().complete(req(List.of("x"))));
    }

    @Test
    void emptyPromptAndUnreachableAreUnavailable() {
        assertThrows(ModelBackend.BackendUnavailableException.class, () -> backend().complete(req(List.of())));
        server.stop(0);
        assertThrows(ModelBackend.BackendUnavailableException.class, () -> backend().complete(req(List.of("x"))));
    }

    private CloudflareBackend embedBackend(String model) {
        var cfg = new CloudflareConfig("acct1", "secret-token", "@cf/test/model",
            "http://127.0.0.1:" + server.getAddress().getPort(), 2000, model);
        return new CloudflareBackend(cfg);
    }

    @Test
    void embedParsesVectorsAndUsesEmbedModel() throws Exception {
        reply = "{\"success\":true,\"result\":{\"data\":[[0.5,1.0],[2.0,3.0]]}}";
        var v = embedBackend("@cf/test/embed").embed(req(List.of("a", "b")));
        assertEquals(List.of(List.of(0.5, 1.0), List.of(2.0, 3.0)), v);
        assertEquals("/accounts/acct1/ai/run/@cf/test/embed", path.get());
        assertTrue(body.get().contains("\"text\""));
    }

    @Test
    void embedUnavailableWhenModelMissingOrResponseMismatch() {
        assertThrows(ModelBackend.BackendUnavailableException.class, () -> embedBackend(null).embed(req(List.of("a"))));
        reply = "{\"success\":true,\"result\":{\"data\":[[1.0]]}}";
        assertThrows(ModelBackend.BackendUnavailableException.class,
            () -> embedBackend("@cf/test/embed").embed(req(List.of("a", "b"))));
    }

    @Test
    void gatewayDegradesWhenCloudflareDown() {
        server.stop(0);
        Clock clock = Clock.fixed(Instant.parse("2026-12-11T00:00:00Z"), ZoneOffset.UTC);
        var gw = new AiGateway(StudentDataDetector.withDefaults(), new RateLimiter(5, 60_000, clock),
            backend(), null, e -> { }, clock);
        assertEquals(Status.DEGRADED, gw.complete(req(List.of("x"))).status());
    }

    @Test
    void configFromEnvRequiresFieldsAndHidesToken() {
        var cfg = CloudflareConfig.fromEnv(Map.of("CF_ACCOUNT_ID", "a", "CF_API_TOKEN", "tok",
            "AI_GATEWAY_TEXT_MODEL", "m"));
        assertEquals(CloudflareConfig.DEFAULT_BASE_URL, cfg.baseUrl());
        assertEquals(CloudflareConfig.DEFAULT_TIMEOUT_MS, cfg.timeoutMs());
        assertFalse(cfg.toString().contains("tok"));
        var e = assertThrows(IllegalArgumentException.class,
            () -> CloudflareConfig.fromEnv(Map.of("CF_ACCOUNT_ID", "a", "AI_GATEWAY_TEXT_MODEL", "m")));
        assertTrue(e.getMessage().contains("CF_API_TOKEN"));
    }

    @Test
    void serviceTokenRules() {
        Instant now = Instant.parse("2026-12-11T00:00:00Z");
        Clock clock = Clock.fixed(now, ZoneOffset.UTC);
        var auth = new ServiceTokenAuthenticator(List.of(
            new ServiceTokenAuthenticator.ServiceToken("english", "tok-en", null),
            new ServiceTokenAuthenticator.ServiceToken("math", "tok-ma", now.minusSeconds(1))), clock);
        assertTrue(auth.authorize("tok-en", "english"));
        assertFalse(auth.authorize("tok-en", "math"));      // subject 不匹配
        assertFalse(auth.authorize("tok-ma", "math"));      // 过期
        assertFalse(auth.authorize(null, "english"));       // 缺失
        assertFalse(auth.authorize("nope", "english"));     // 未知
        assertEquals(4, auth.rejectedCount());
    }
}
