package jidoraku.lelexue.aigateway;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.sun.net.httpserver.HttpServer;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Map;
import java.util.concurrent.atomic.AtomicReference;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class OpenAiCompatBackendTest {
    private HttpServer server;
    private final AtomicReference<String> path = new AtomicReference<>();
    private final AtomicReference<String> auth = new AtomicReference<>();
    private final AtomicReference<String> body = new AtomicReference<>();
    private volatile int status = 200;
    private volatile String reply = "{\"choices\":[{\"message\":{\"content\":\"你好\"}}]}";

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

    private OpenAiCompatBackend backend(String key, String embedModel) {
        return new OpenAiCompatBackend(new OpenAiCompatConfig(
            "http://127.0.0.1:" + server.getAddress().getPort() + "/v1/", key, "m-text", embedModel, 2000));
    }

    private GatewayRequest req(List<String> texts) {
        return new GatewayRequest("english", Purpose.ITEM_GEN, null, List.of("stem"), texts, Map.of());
    }

    @Test
    void completeCallsChatCompletionsWithBearer() throws Exception {
        assertEquals("你好", backend("secret-key", null).complete(req(List.of("apple"))));
        assertEquals("/v1/chat/completions", path.get());
        assertEquals("Bearer secret-key", auth.get());
        assertTrue(body.get().contains("\"model\":\"m-text\""));
        assertTrue(body.get().contains("apple"));
    }

    @Test
    void noKeyMeansNoAuthHeader() throws Exception {
        backend(null, null).complete(req(List.of("x")));
        assertNull(auth.get());
    }

    @Test
    void embedParsesVectors() throws Exception {
        reply = "{\"data\":[{\"embedding\":[0.5,1]},{\"embedding\":[2,3]}]}";
        var v = backend("k", "m-emb").embed(req(List.of("a", "b")));
        assertEquals("/v1/embeddings", path.get());
        assertEquals(List.of(List.of(0.5, 1.0), List.of(2.0, 3.0)), v);
        assertTrue(body.get().contains("m-emb"));
    }

    @Test
    void embedErrors() {
        assertThrows(ModelBackend.BackendUnavailableException.class,
            () -> backend("k", null).embed(req(List.of("a"))));
        reply = "{\"data\":[]}";
        assertThrows(ModelBackend.BackendUnavailableException.class,
            () -> backend("k", "m").embed(req(List.of("a"))));
    }

    @Test
    void failuresMapToUnavailableWithoutLeakingSecrets() {
        status = 500;
        var e = assertThrows(ModelBackend.BackendUnavailableException.class,
            () -> backend("secret-key", null).complete(req(List.of("x"))));
        assertFalse(e.getMessage().contains("secret-key"));
        status = 200;
        reply = "not json";
        assertThrows(ModelBackend.BackendUnavailableException.class, () -> backend("k", null).complete(req(List.of("x"))));
        reply = "{\"choices\":[]}";
        assertThrows(ModelBackend.BackendUnavailableException.class, () -> backend("k", null).complete(req(List.of("x"))));
        assertThrows(ModelBackend.BackendUnavailableException.class, () -> backend("k", null).complete(req(List.of())));
        server.stop(0);
        assertThrows(ModelBackend.BackendUnavailableException.class, () -> backend("k", null).complete(req(List.of("x"))));
    }

    private OpenAiCompatBackend streaming(int timeoutMs) {
        return new OpenAiCompatBackend(new OpenAiCompatConfig(
            "http://127.0.0.1:" + server.getAddress().getPort() + "/v1", "secret-key", "m-text", null, timeoutMs, true));
    }

    @Test
    void streamJoinsPiecesAndSkipsHeartbeat() throws Exception {
        reply = """
            data: {"choices":[{"delta":{"role":"assistant","content":""}}]}

            : keep-alive

            data: {"choices":[{"delta":{"content":"你"}}]}

            data: {"choices":[{"delta":{"content":"好"}}]}

            data: {"choices":[{"delta":{},"finish_reason":"stop"}]}

            data: [DONE]

            """;
        assertEquals("你好", streaming(2000).complete(req(List.of("x"))));
        assertTrue(body.get().contains("\"stream\":true"));
    }

    @Test
    void streamErrorOrTruncationIsUnavailable() {
        reply = "data: {\"choices\":[{\"delta\":{\"content\":\"半\"}}]}\n\n";
        assertThrows(ModelBackend.BackendUnavailableException.class, () -> streaming(2000).complete(req(List.of("x"))));
        reply = "data: {\"error\":{\"code\":502}}\n\ndata: [DONE]\n\n";
        assertThrows(ModelBackend.BackendUnavailableException.class, () -> streaming(2000).complete(req(List.of("x"))));
    }

    @Test
    void timeoutCoversStreamedBody() {
        server.createContext("/v1/chat/completions", ex -> {
            ex.getRequestBody().readAllBytes();
            ex.sendResponseHeaders(200, 0);
            ex.getResponseBody().write(": keep-alive\n\n".getBytes(StandardCharsets.UTF_8));
            ex.getResponseBody().flush();
            try {
                Thread.sleep(1500);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
            }
            ex.close();
        });
        var e = assertThrows(ModelBackend.BackendUnavailableException.class,
            () -> streaming(300).complete(req(List.of("x"))));
        assertEquals("compat timeout", e.getMessage());
    }

    @Test
    void configReadsStreamAndOwnTimeout() {
        var c = OpenAiCompatConfig.fromEnv(Map.of("AI_COMPAT_BASE_URL", "http://h/v1", "AI_COMPAT_TEXT_MODEL", "q",
            "AI_GATEWAY_TIMEOUT_MS", "1000", "AI_COMPAT_TIMEOUT_MS", "300000", "AI_COMPAT_STREAM", "true"));
        assertEquals(300000, c.timeoutMs());
        assertTrue(c.stream());
        var d = OpenAiCompatConfig.fromEnv(Map.of("AI_COMPAT_BASE_URL", "http://h/v1", "AI_COMPAT_TEXT_MODEL", "q",
            "AI_GATEWAY_TIMEOUT_MS", "1000"));
        assertEquals(1000, d.timeoutMs());
        assertFalse(d.stream());
    }

    @Test
    void configValidationAndToStringHidesKey() {
        assertThrows(IllegalArgumentException.class, () -> new OpenAiCompatConfig("", "k", "m", null, 0));
        assertThrows(IllegalArgumentException.class, () -> new OpenAiCompatConfig("http://h/v1", "k", " ", null, 0));
        var c = OpenAiCompatConfig.fromEnv(Map.of("AI_COMPAT_BASE_URL", "http://h/v1/",
            "AI_COMPAT_API_KEY", "topsecret", "AI_COMPAT_TEXT_MODEL", "q"));
        assertEquals("http://h/v1", c.baseUrl());
        assertFalse(c.toString().contains("topsecret"));
    }
}
