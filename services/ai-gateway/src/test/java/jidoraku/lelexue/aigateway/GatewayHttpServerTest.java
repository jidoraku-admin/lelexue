package jidoraku.lelexue.aigateway;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.net.InetSocketAddress;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class GatewayHttpServerTest {
    private GatewayHttpServer server;
    private final List<AuditLog.Entry> log = new ArrayList<>();
    private final HttpClient client = HttpClient.newHttpClient();
    private ServiceTokenAuthenticator auth;

    @BeforeEach
    void start() throws Exception {
        Clock clock = Clock.fixed(Instant.parse("2026-12-11T00:00:00Z"), ZoneOffset.UTC);
        auth = new ServiceTokenAuthenticator(
            List.of(new ServiceTokenAuthenticator.ServiceToken("english", "tok-en", null)), clock);
        var gw = new AiGateway(StudentDataDetector.withDefaults(), new RateLimiter(1, 60_000, clock),
            new ModelBackend() {
                public String complete(GatewayRequest r) { return "生成文本"; }
                public List<List<Double>> embed(GatewayRequest r) { return List.of(List.of(0.5, 0.25)); }
            }, null, log::add, clock);
        var idx = new InMemoryContentIndex();
        idx.add("english", "a", "apple", java.util.Map.of("unit", "1"), List.of(0.5, 0.25));
        idx.add("math", "m", "triangle", java.util.Map.of("unit", "1"), List.of(0.5, 0.25));
        gw.withIndex(idx);
        server = new GatewayHttpServer(gw, auth, new InetSocketAddress("127.0.0.1", 0));
        server.start();
    }

    @AfterEach
    void stop() { server.stop(); }

    private HttpResponse<String> post(String token, String body) throws Exception {
        return post("/v1/complete", token, body);
    }

    private HttpResponse<String> post(String path, String token, String body) throws Exception {
        var b = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + server.port() + path))
            .POST(HttpRequest.BodyPublishers.ofString(body));
        if (token != null) {
            b.header("Authorization", "Bearer " + token);
        }
        return client.send(b.build(), HttpResponse.BodyHandlers.ofString());
    }

    private static final String OK_BODY =
        "{\"subject\":\"english\",\"purpose\":\"item_gen\",\"fieldNames\":[\"topic\"],\"texts\":[\"unit 1\"]}";

    @Test
    void validTokenReturnsOk() throws Exception {
        var r = post("tok-en", OK_BODY);
        assertEquals(200, r.statusCode());
        assertTrue(r.body().contains("\"status\":\"OK\""));
        assertTrue(r.body().contains("生成文本"));
        assertEquals(1, log.size());
    }

    @Test
    void missingOrWrongTokenIs401AndNotAudited() throws Exception {
        assertEquals(401, post(null, OK_BODY).statusCode());
        assertEquals(401, post("bad", OK_BODY).statusCode());
        assertEquals(2, auth.rejectedCount());
        assertEquals(0, log.size());
    }

    @Test
    void subjectMismatchIs401() throws Exception {
        var body = OK_BODY.replace("english", "math");
        assertEquals(401, post("tok-en", body).statusCode());
    }

    @Test
    void badJsonOrPurposeIs400() throws Exception {
        assertEquals(400, post("tok-en", "not json").statusCode());
        assertEquals(400, post("tok-en", OK_BODY.replace("item_gen", "chat")).statusCode());
    }

    @Test
    void studentDataIsRejectedNotSentToCloud() throws Exception {
        var body = "{\"subject\":\"english\",\"purpose\":\"item_gen\",\"userId\":\"u1\",\"fieldNames\":[\"topic\"]}";
        var r = post("tok-en", body);
        assertEquals(422, r.statusCode());
        assertFalse(r.body().contains("生成文本"));
    }

    @Test
    void rateLimitedIs429() throws Exception {
        assertEquals(200, post("tok-en", OK_BODY).statusCode());
        assertEquals(429, post("tok-en", OK_BODY).statusCode());
    }

    @Test
    void getIs405() throws Exception {
        var req = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + server.port() + "/v1/complete")).GET().build();
        assertEquals(405, client.send(req, HttpResponse.BodyHandlers.ofString()).statusCode());
    }

    private static final String EMBED_BODY =
        "{\"subject\":\"english\",\"purpose\":\"embed_content\",\"texts\":[\"unit 1 words\"]}";

    @Test
    void embedReturnsVectors() throws Exception {
        var r = post("/v1/embed", "tok-en", EMBED_BODY);
        assertEquals(200, r.statusCode());
        assertTrue(r.body().contains("\"vectors\":[[0.5,0.25]]"));
    }

    @Test
    void embedRequiresValidToken() throws Exception {
        assertEquals(401, post("/v1/embed", null, EMBED_BODY).statusCode());
        assertEquals(401, post("/v1/embed", "bad", EMBED_BODY).statusCode());
    }

    @Test
    void embedWithOtherPurposeOrStudentDataIs422() throws Exception {
        assertEquals(422, post("/v1/embed", "tok-en", OK_BODY).statusCode());
        var body = "{\"subject\":\"english\",\"purpose\":\"embed_content\",\"userId\":\"u1\",\"texts\":[\"x\"]}";
        var r = post("/v1/embed", "tok-en", body);
        assertEquals(422, r.statusCode());
        assertFalse(r.body().contains("0.5"));
    }

    private static final String RETRIEVE_BODY =
        "{\"subject\":\"english\",\"query\":\"fruit\",\"filter\":{\"unit\":\"1\"},\"topK\":3}";

    @Test
    void retrieveReturnsChunksOfOwnSubjectOnly() throws Exception {
        var r = post("/v1/retrieve", "tok-en", RETRIEVE_BODY);
        assertEquals(200, r.statusCode());
        assertTrue(r.body().contains("apple"));
        assertFalse(r.body().contains("triangle"));
    }

    @Test
    void retrieveRequiresMatchingToken() throws Exception {
        assertEquals(401, post("/v1/retrieve", null, RETRIEVE_BODY).statusCode());
        assertEquals(401, post("/v1/retrieve", "tok-en", RETRIEVE_BODY.replace("english", "math")).statusCode());
    }

    @Test
    void retrieveBadRequestIs400AndStudentFilterKeyIs422() throws Exception {
        assertEquals(400, post("/v1/retrieve", "tok-en", "{\"subject\":\"english\"}").statusCode());
        var body = "{\"subject\":\"english\",\"query\":\"x\",\"filter\":{\"userId\":\"u1\"}}";
        var r = post("/v1/retrieve", "tok-en", body);
        assertEquals(422, r.statusCode());
        assertFalse(r.body().contains("apple"));
    }
}
