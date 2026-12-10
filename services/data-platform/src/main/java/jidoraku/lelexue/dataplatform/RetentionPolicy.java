package jidoraku.lelexue.dataplatform;

import java.time.Duration;
import java.util.function.Function;

/**
 * 发件箱保留期（D-11a、D-11b）。已发布事件默认 7 天，死信默认 30 天（0037）。
 * 后台配置只需构造本对象传入存储实现；不传则用默认值。
 */
public record RetentionPolicy(Duration sent, Duration dead) {

    public static final RetentionPolicy DEFAULT = new RetentionPolicy(Duration.ofDays(7), Duration.ofDays(30));

    public RetentionPolicy {
        if (sent == null || dead == null || sent.isNegative() || sent.isZero() || dead.isNegative() || dead.isZero()) {
            throw new IllegalArgumentException("保留期必须为正");
        }
    }

    public static RetentionPolicy ofDays(long sentDays, long deadDays) {
        return new RetentionPolicy(Duration.ofDays(sentDays), Duration.ofDays(deadDays));
    }

    public static final String SENT_DAYS_KEY = "lelexue.outbox.retention.sent-days";
    public static final String DEAD_DAYS_KEY = "lelexue.outbox.retention.dead-days";

    /**
     * 从后台配置读取保留期（data-platform-mastery §3）。lookup 返回 null 或空白表示未配置，用默认值；
     * 非法值（非整数、非正）抛 IllegalArgumentException，避免静默回退造成数据误删。
     */
    public static RetentionPolicy fromConfig(Function<String, String> lookup) {
        long sent = days(lookup, SENT_DAYS_KEY, DEFAULT.sent().toDays());
        long dead = days(lookup, DEAD_DAYS_KEY, DEFAULT.dead().toDays());
        return ofDays(sent, dead);
    }

    /** 系统属性优先，其次环境变量（键中 . 与 - 换成 _ 并大写）。 */
    public static RetentionPolicy fromEnvironment() {
        return fromConfig(k -> {
            String v = System.getProperty(k);
            return v != null ? v : System.getenv(k.replaceAll("[.-]", "_").toUpperCase());
        });
    }

    private static long days(Function<String, String> lookup, String key, long dflt) {
        String v = lookup.apply(key);
        if (v == null || v.isBlank()) {
            return dflt;
        }
        try {
            return Long.parseLong(v.trim());
        } catch (NumberFormatException e) {
            throw new IllegalArgumentException("保留期配置非整数：" + key + "=" + v, e);
        }
    }
}
