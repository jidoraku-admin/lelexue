package jidoraku.lelexue.dataplatform;

import com.mysql.cj.jdbc.MysqlDataSource;
import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.time.Clock;
import java.util.concurrent.Executors;
import javax.sql.DataSource;
import org.flywaydb.core.Flyway;

/**
 * 数据平台正式启动入口（D-31），替代 deploy/jidoraku02/DataPlatformServer.java。
 *
 * <p>只做装配：Flyway 迁移 → 埋点接收、推荐奖励接收（默认关闭）、掌握事件与进度同步接收挂到 JDK HttpServer。
 * 配置全部来自环境变量，见 {@link DataPlatformConfig}；配置 DATA_PLATFORM_IDENTITY_DB_URL（身份库只读）后才开启需会话令牌的接口。
 * 运行：java -jar data-platform-&lt;version&gt;-exec.jar
 */
public final class DataPlatformMain {
    private DataPlatformMain() {}

    public static void main(String[] args) throws Exception {
        DataPlatformConfig cfg = DataPlatformConfig.fromEnv(System.getenv());
        Flyway.configure().dataSource(cfg.dbUrl(), cfg.dbUser(), cfg.dbPassword())
                .locations("classpath:db/migration").load().migrate();
        DataSource ds = dataSource(cfg.dbUrl(), cfg);
        HttpServer server = build(cfg, ds, Clock.systemUTC());
        server.start();
        // D-35：每小时按保留期环境变量清理一轮；未配置的表不清理并告警。
        DataRetentionJob retention = new DataRetentionJob(ds, Clock.systemUTC(), System::getenv, System.err::println);
        java.util.concurrent.Executors.newSingleThreadScheduledExecutor(r -> {
            Thread t = new Thread(r, "retention");
            t.setDaemon(true);
            return t;
        }).scheduleWithFixedDelay(retention::runOnce, 1, 60, java.util.concurrent.TimeUnit.MINUTES);
        System.out.println("data-platform listening on " + cfg.bindHost() + ":" + server.getAddress().getPort());
    }

    /** 装配 HttpServer（不启动）。 */
    static HttpServer build(DataPlatformConfig cfg, DataSource ds, Clock clock) throws IOException {
        HttpServer server = HttpServer.create(
                new InetSocketAddress(InetAddress.getByName(cfg.bindHost()), cfg.port()), 0);
        AnalyticsReceiver analytics = new AnalyticsReceiver(new JdbcAnalyticsIngest(ds, clock));
        server.createContext(AnalyticsReceiver.INGEST_PATH, analytics.httpHandler());
        server.createContext(ReferralRewardReceiver.INGEST_PATH,
                new ReferralRewardReceiver(new JdbcReferralRewardIngest(ds, clock), cfg.referralEnabled()).httpHandler());
        server.createContext(AccountDataDeletion.PATH,
                new AccountDataDeletion(ds, clock, cfg.opsToken()).httpHandler());
        if (cfg.identityDbUrl().isEmpty()) {
            System.out.println("mastery/progress receivers disabled: DATA_PLATFORM_IDENTITY_DB_URL not set");
        } else {
            DataSource identityDs = dataSource(cfg.identityDbUrl(), cfg);
            JdbcSessionVerifier sessions = new JdbcSessionVerifier(identityDs, clock);
            ConsentGate consent = new JdbcConsentGate(identityDs);
            analytics.withConsent(consent);
            server.createContext(MasteryEventReceiver.PATH,
                    new MasteryEventReceiver(sessions, new JdbcOutboxStore(ds), clock)
                            .withConsent(consent).httpHandler());
            server.createContext(ProgressSyncReceiver.PATH,
                    new ProgressSyncReceiver(sessions, ds, clock).withConsent(consent).httpHandler());
            server.createContext(ProgressSnapshotsQuery.PATH,
                    new ProgressSnapshotsQuery(sessions, ds).httpHandler());
            server.createContext(AccountDataExport.PATH,
                    new AccountDataExport(sessions, ds).httpHandler());
            server.createContext(MasterySummaryQuery.PATH,
                    new MasterySummaryQuery(sessions, new JdbcGuardianLinks(identityDs), ds).httpHandler());
        }
        FilmUrlSigner films = FilmUrlSigner.fromEnv(System.getenv(), clock);
        server.createContext(FilmUrlSigner.PATH, films.httpHandler());
        server.createContext("/healthz", ex -> {
            try (ex) {
                byte[] ok = "ok".getBytes();
                ex.sendResponseHeaders(200, ok.length);
                ex.getResponseBody().write(ok);
            }
        });
        server.setExecutor(Executors.newFixedThreadPool(8));
        return server;
    }

    private static DataSource dataSource(String url, DataPlatformConfig cfg) {
        MysqlDataSource ds = new MysqlDataSource();
        ds.setUrl(url);
        ds.setUser(cfg.dbUser());
        ds.setPassword(cfg.dbPassword());
        return ds;
    }
}
