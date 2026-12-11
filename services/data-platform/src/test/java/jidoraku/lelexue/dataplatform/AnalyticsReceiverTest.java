package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

/** 载荷样例取自英语 analyticsPayload（apps/english/lib/domain/analytics_upload.dart）的输出格式。 */
class AnalyticsReceiverTest {

    private AnalyticsReceiver receiver;

    @BeforeEach
    void setUp() {
        var ds = MysqlTestDatabase.reset();
        receiver = new AnalyticsReceiver(new JdbcAnalyticsIngest(ds,
                Clock.fixed(Instant.parse("2026-12-08T10:00:00Z"), ZoneOffset.UTC)));
    }

    private static String payload(String id, String type, String props) {
        return "{\"eventId\":\"" + id + "\",\"userId\":\"u1\",\"subject\":\"english\",\"type\":\"" + type
                + "\",\"occurredAt\":\"2026-12-08T09:59:00.000Z\",\"unitCode\":\"Unit 1\",\"props\":" + props + "}";
    }

    @Test
    void acceptsThenDedupes() {
        String p = payload("en-u1-0001", "diagnostic_complete",
                "{\"startBand\":2,\"answered\":8,\"stoppedEarly\":false,\"withinBudget\":true}");
        assertEquals(AnalyticsReceiver.Outcome.ACCEPTED, receiver.receive(p));
        assertEquals(AnalyticsReceiver.Outcome.DUPLICATE, receiver.receive(p));
    }

    @Test
    void firstOutpostPropsAccepted() {
        assertEquals(AnalyticsReceiver.Outcome.ACCEPTED, receiver.receive(payload("en-u1-0002",
                "first_outpost_complete", "{\"attempts\":1,\"elapsedSeconds\":95.5,\"passed\":true}")));
    }

    @Test
    void rejectsUnknownTypeUnknownPropAndGarbage() {
        assertEquals(AnalyticsReceiver.Outcome.REJECTED, receiver.receive(payload("x1", "bogus", "{}")));
        assertEquals(AnalyticsReceiver.Outcome.REJECTED, receiver.receive(payload("x2", "login", "{\"name\":\"小明\"}")));
        assertEquals(AnalyticsReceiver.Outcome.REJECTED, receiver.receive(payload("x3", "login", "{\"source\":[1]}")));
        assertEquals(AnalyticsReceiver.Outcome.REJECTED, receiver.receive("not json"));
        assertEquals(AnalyticsReceiver.Outcome.REJECTED, receiver.receive("{}"));
    }

    /** D-22 联调：英语 AnalyticsEventType 的 8 个 wireName 全部被接收端接受（apps/english/lib/domain/analytics.dart）。 */
    @Test
    void acceptsAllEnglishEventWireNames() {
        String[] types = {"login", "practice_submit", "acceptance_submit", "review_complete",
                "daily_plan_complete", "remediation_complete", "diagnostic_complete", "first_outpost_complete"};
        int i = 0;
        for (String t : types) {
            assertEquals(AnalyticsReceiver.Outcome.ACCEPTED,
                    receiver.receive(payload("en-u1-joint-" + i++, t, "{}")), t);
        }
    }

    /** D-22 联调：接收端事件类型与属性白名单必须与英语 analytics.dart 逐项一致（读取英语源码核对）。 */
    @Test
    void whitelistsMatchEnglishAnalyticsDart() throws Exception {
        java.nio.file.Path dart = java.nio.file.Path.of("../../apps/english/lib/domain/analytics.dart");
        if (!java.nio.file.Files.exists(dart)) dart = java.nio.file.Path.of("apps/english/lib/domain/analytics.dart");
        assertTrue(java.nio.file.Files.exists(dart), "找不到英语 analytics.dart");
        String src = java.nio.file.Files.readString(dart);
        var wire = new java.util.HashSet<String>();
        var m1 = java.util.regex.Pattern.compile("\\w+\\('([a-z_]+)'\\)").matcher(
                src.substring(0, src.indexOf("const AnalyticsEventType")));
        while (m1.find()) wire.add(m1.group(1));
        assertEquals(AnalyticsEvent.TYPES, wire);
        int a = src.indexOf("analyticsPropKeys = <String>{");
        String block = src.substring(a, src.indexOf("};", a));
        var keys = new java.util.HashSet<String>();
        var m2 = java.util.regex.Pattern.compile("'(\\w+)'").matcher(block);
        while (m2.find()) keys.add(m2.group(1));
        assertEquals(AnalyticsEvent.PROP_KEYS, keys);
    }

    @Test
    void httpHandlerMountedAtIngestPath() throws Exception {
        var server = com.sun.net.httpserver.HttpServer.create(new java.net.InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext(AnalyticsReceiver.INGEST_PATH, receiver.httpHandler());
        server.start();
        try {
            var client = java.net.http.HttpClient.newHttpClient();
            var uri = java.net.URI.create("http://127.0.0.1:" + server.getAddress().getPort()
                    + AnalyticsReceiver.INGEST_PATH);
            String p = payload("en-u1-0100", "first_outpost_complete",
                    "{\"attempts\":1,\"elapsedSeconds\":9.5,\"passed\":true}");
            var post = java.net.http.HttpRequest.newBuilder(uri)
                    .POST(java.net.http.HttpRequest.BodyPublishers.ofString(p)).build();
            var r1 = client.send(post, java.net.http.HttpResponse.BodyHandlers.ofString());
            assertEquals(200, r1.statusCode());
            assertTrue(r1.body().contains("accepted"));
            assertTrue(client.send(post, java.net.http.HttpResponse.BodyHandlers.ofString()).body()
                    .contains("duplicate"));
            var get = java.net.http.HttpRequest.newBuilder(uri).GET().build();
            assertEquals(405, client.send(get, java.net.http.HttpResponse.BodyHandlers.ofString()).statusCode());
        } finally {
            server.stop(0);
        }
    }
}
