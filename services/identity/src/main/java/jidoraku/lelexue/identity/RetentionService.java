package jidoraku.lelexue.identity;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.core.env.Environment;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import javax.sql.DataSource;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Clock;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * 按保留期定时清理（S-74-e，docs/architecture/shared/data-inventory.md）。
 * 保留期天数只来自环境变量，不写死数值；未配置（或非正整数）的项不清理并告警（缺省不删）。
 * 本任务只处理三项：登录审计、已处理反馈、过期会话。其余 identity 表不在本行范围。
 */
@Service
public class RetentionService {

    public static final String LOGIN_AUDIT_DAYS = "LELEXUE_RETENTION_IDENTITY_LOGIN_AUDIT_DAYS";
    public static final String FEEDBACK_DAYS = "LELEXUE_RETENTION_IDENTITY_FEEDBACK_DAYS";
    public static final String SESSION_DAYS = "LELEXUE_RETENTION_IDENTITY_SESSION_DAYS";

    private static final Logger LOG = LoggerFactory.getLogger(RetentionService.class);

    private final DataSource dataSource;
    private final Environment env;
    private final Clock clock;

    @Autowired
    public RetentionService(DataSource dataSource, Environment env) {
        this(dataSource, env, Clock.systemUTC());
    }

    RetentionService(DataSource dataSource, Environment env, Clock clock) {
        this.dataSource = dataSource;
        this.env = env;
        this.clock = clock;
    }

    /** 每日一次；cron 可由 LELEXUE_RETENTION_CRON 覆盖。 */
    @Scheduled(cron = "${LELEXUE_RETENTION_CRON:0 30 3 * * *}")
    public void scheduledRun() {
        try {
            run();
        } catch (RuntimeException e) {
            LOG.error("identity retention run failed: {}", e.getMessage());
        }
    }

    /** 返回每项删除行数；未配置的项不在结果里。 */
    public Map<String, Integer> run() {
        Map<String, Integer> deleted = new LinkedHashMap<>();
        try (Connection c = dataSource.getConnection()) {
            Instant cutoff = cutoff(LOGIN_AUDIT_DAYS);
            if (cutoff != null) {
                deleted.put("identity_login_audit", exec(c,
                        "DELETE FROM identity_login_audit WHERE occurred_at < ?", cutoff));
            }
            cutoff = cutoff(FEEDBACK_DAYS);
            if (cutoff != null) {
                deleted.put("identity_feedback", exec(c,
                        "DELETE FROM identity_feedback WHERE status IN ('rejected','duplicate','done') "
                                + "AND reviewed_at < ?", cutoff));
            }
            cutoff = cutoff(SESSION_DAYS);
            if (cutoff != null) {
                // 只清已过期或已吊销且超过保留期的会话，未过期会话不动。
                deleted.put("identity_session", exec(c,
                        "DELETE FROM identity_session WHERE expires_at < ? "
                                + "OR (revoked_at IS NOT NULL AND revoked_at < ?)", cutoff, cutoff));
            }
        } catch (SQLException e) {
            throw new IdentityException("retention cleanup failed: " + e.getMessage());
        }
        LOG.info("identity retention deleted rows: {}", deleted);
        return deleted;
    }

    private Instant cutoff(String key) {
        Long days = parse(env.getProperty(key));
        if (days == null) {
            LOG.warn("retention not configured, skip cleanup: {}", key);
            return null;
        }
        return clock.instant().minus(days, ChronoUnit.DAYS);
    }

    static Long parse(String raw) {
        if (raw == null || raw.isBlank()) {
            return null;
        }
        try {
            long v = Long.parseLong(raw.trim());
            return v > 0 ? v : null;
        } catch (NumberFormatException e) {
            return null;
        }
    }

    private static int exec(Connection c, String sql, Instant... cutoffs) throws SQLException {
        try (PreparedStatement ps = c.prepareStatement(sql)) {
            for (int i = 0; i < cutoffs.length; i++) {
                ps.setTimestamp(i + 1, Timestamp.from(cutoffs[i]));
            }
            return ps.executeUpdate();
        }
    }
}
