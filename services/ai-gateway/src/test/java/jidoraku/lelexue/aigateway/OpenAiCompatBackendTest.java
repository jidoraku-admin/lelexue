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
