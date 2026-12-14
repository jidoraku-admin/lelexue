import com.mysql.cj.jdbc.MysqlDataSource;
import com.sun.net.httpserver.HttpServer;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.time.Clock;
import java.util.concurrent.Executors;
import jidoraku.lelexue.dataplatform.AnalyticsReceiver;
import jidoraku.lelexue.dataplatform.JdbcAnalyticsIngest;
import jidoraku.lelexue.dataplatform.JdbcReferralRewardIngest;
import jidoraku.lelexue.dataplatform.ReferralRewardReceiver;
import org.flywaydb.core.Flyway;

/**
 * 测试环境用的数据平台启动器（S-45-z 部署，jidoraku02）。
 *
 * <p>services/data-platform 目前只提供处理器，没有自带启动入口；这里只做装配，不含业务逻辑：
 * Flyway 迁移 → 埋点接收（D-22）与推荐奖励接收（默认关闭）挂到 JDK HttpServer。
 * 全部配置来自环境变量（0077 第 4 条），只监听本机地址，对外由反向代理按白名单转发。
 *
 * <p>用 Java 源文件模式运行：java -cp "data-platform.jar;依赖目录/*" DataPlatformServer.java
 */
public final class DataPlatformServer {
    public static void main(String[] args) throws Exception {
        String url = req("DATA_PLATFORM_DB_URL");
        String user = req("DATA_PLATFORM_DB_USER");
        String password = req("DATA_PLATFORM_DB_PASSWORD");
        String host = env("DATA_PLATFORM_BIND_HOST", "127.0.0.1");
        int port = Integer.parseInt(env("DATA_PLATFORM_PORT", "8082"));
        boolean referral = Boolean.parseBoolean(env("DATA_PLATFORM_REFERRAL_ENABLED", "false"));

        Flyway.configure().dataSource(url, user, password).locations("classpath:db/migration").load().migrate();

        MysqlDataSource ds = new MysqlDataSource();
        ds.setUrl(url);
        ds.setUser(user);
        ds.setPassword(password);

        Clock clock = Clock.systemUTC();
        HttpServer server = HttpServer.create(new InetSocketAddress(InetAddress.getByName(host), port), 0);
        server.createContext(AnalyticsReceiver.INGEST_PATH,
                new AnalyticsReceiver(new JdbcAnalyticsIngest(ds, clock)).httpHandler());
        server.createContext(ReferralRewardReceiver.INGEST_PATH,
                new ReferralRewardReceiver(new JdbcReferralRewardIngest(ds, clock), referral).httpHandler());
        server.createContext("/healthz", ex -> {
            try (ex) {
                byte[] ok = "ok".getBytes();
                ex.sendResponseHeaders(200, ok.length);
                ex.getResponseBody().write(ok);
            }
        });
        server.setExecutor(Executors.newFixedThreadPool(8));
        server.start();
        System.out.println("data-platform listening on " + host + ":" + port);
    }

    private static String env(String k, String d) {
        String v = System.getenv(k);
        return (v == null || v.isBlank()) ? d : v.trim();
    }

    private static String req(String k) {
        String v = System.getenv(k);
        if (v == null || v.isBlank()) {
            throw new IllegalArgumentException("missing config: " + k);
        }
        return v.trim();
    }
}
