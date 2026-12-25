package jidoraku.lelexue.dataplatform;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.function.Consumer;
import java.util.function.Function;
import javax.sql.DataSource;

/**
 * D-35 定期清理（数据平台侧，与 S-74-e 配合）：按 docs/architecture/shared/data-inventory.md 的保留期配置项，
 * 清理答题明细、掌握度发布、消费授予、埋点、进度快照、推荐奖励。
 * 配置项为环境变量 LELEXUE_RETENTION_&lt;表名大写&gt;_DAYS；<b>未配置或非法（非整数、非正）一律不清理</b>并告警，
 * 不写死任何天数（具体数值【待律师定】）。发件箱仍由 {@link OutboxStore#purge} 与 {@link RetentionPolicy} 负责，本类不碰。
 * 每张表独立事务；一张表失败只告警，不影响其他表，下一轮重试。
 */
public final class DataRetentionJob {

    /** 表名 → 判定过期的时间列（均为 UTC DATETIME(3)）。 */
    static final Map<String, String> TABLES = new LinkedHashMap<>();

    static {
        TABLES.put("mastery_attempt", "answered_at");
        TABLES.put("mastery_published", "published_at");
        TABLES.put("consumer_grant", "granted_at");
        TABLES.put("analytics_event", "received_at");
        TABLES.put("progress_snapshot", "updated_at");
        TABLES.put("referral_reward", "received_at");
    }

    private final DataSource dataSource;
    private final Clock clock;
    private final Function<String, String> env;
    private final Consumer<String> warn;

    public DataRetentionJob(DataSource dataSource, Clock clock, Function<String, String> env, Consumer<String> warn) {
        this.dataSource = dataSource;
        this.clock = clock;
        this.env = env;
        this.warn = warn;
    }

    public static String envKey(String table) {
        return "LELEXUE_RETENTION_" + table.toUpperCase() + "_DAYS";
    }

    /** 跑一轮，返回各表删除行数（未配置或失败的表不在结果里）。 */
    public Map<String, Integer> runOnce() {
        Map<String, Integer> deleted = new LinkedHashMap<>();
        Instant now = clock.instant();
        for (Map.Entry<String, String> t : TABLES.entrySet()) {
            Duration keep = parse(envKey(t.getKey()));
            if (keep == null) continue;
            LocalDateTime cutoff = LocalDateTime.ofInstant(now.minus(keep), ZoneOffset.UTC);
            String sql = "DELETE FROM " + t.getKey() + " WHERE " + t.getValue() + " < ?";
            try (Connection c = dataSource.getConnection(); PreparedStatement ps = c.prepareStatement(sql)) {
                ps.setTimestamp(1, Timestamp.valueOf(cutoff));
                deleted.put(t.getKey(), ps.executeUpdate());
            } catch (SQLException | RuntimeException ex) {
                warn.accept("retention: " + t.getKey() + " 清理失败，下一轮重试：" + ex.getClass().getSimpleName());
            }
        }
        return deleted;
    }

    private Duration parse(String key) {
        String v = env.apply(key);
        if (v == null || v.isBlank()) {
            warn.accept("retention: " + key + " 未配置，不清理");
            return null;
        }
        try {
            long days = Long.parseLong(v.trim());
            if (days > 0) return Duration.ofDays(days);
        } catch (NumberFormatException ignored) {
            // 落到下面的告警
        }
        warn.accept("retention: " + key + " 非法（需正整数），不清理");
        return null;
    }
}
