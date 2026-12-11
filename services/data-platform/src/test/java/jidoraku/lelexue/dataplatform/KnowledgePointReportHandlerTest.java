package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import com.sun.net.httpserver.HttpServer;
import java.math.BigDecimal;
import java.net.InetSocketAddress;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import javax.sql.DataSource;
import org.junit.jupiter.api.Test;

class KnowledgePointReportHandlerTest {

    private static final Instant T0 = Instant.parse("2026-12-11T10:00:00Z");

    @Test
    void servesReadOnlyReportOverHttp() throws Exception {
        DataSource ds = MysqlTestDatabase.reset();
        MysqlMasteryService svc = new MysqlMasteryService(ds, Clock.fixed(T0, ZoneOffset.UTC), List.of(
                new MasteryRule("math", 1, null, new BigDecimal("0.8"), 2, WindowKind.ATTEMPT)));
        KnowledgePointId k = new KnowledgePointId("math.g3.v1.u01.k001");
        svc.record("u1", k, new AnswerAttempt("a0", true, null, T0));
        svc.record("u1", k, new AnswerAttempt("a1", true, null, T0.plusSeconds(1)));

        HttpServer server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext(KnowledgePointReportHandler.PATH,
                new KnowledgePointReportHandler(new KnowledgePointReportQuery(ds)).httpHandler());
        server.start();
        try {
            String base = "http://127.0.0.1:" + server.getAddress().getPort() + KnowledgePointReportHandler.PATH;
            HttpClient c = HttpClient.newHttpClient();
            HttpResponse<String> ok = c.send(HttpRequest.newBuilder(URI.create(base + "?userId=u1&subject=math")).build(),
                    HttpResponse.BodyHandlers.ofString());
            assertEquals(200, ok.statusCode());
            assertTrue(ok.body().contains("\"knowledgePointId\":\"" + k.value() + "\""), ok.body());
            assertTrue(ok.body().contains("\"attempts\":2"), ok.body());
            assertEquals(400, c.send(HttpRequest.newBuilder(URI.create(base + "?userId=u1")).build(),
                    HttpResponse.BodyHandlers.ofString()).statusCode());
            assertEquals(405, c.send(HttpRequest.newBuilder(URI.create(base + "?userId=u1&subject=math"))
                    .POST(HttpRequest.BodyPublishers.noBody()).build(), HttpResponse.BodyHandlers.ofString()).statusCode());
        } finally {
            server.stop(0);
        }
    }
}
