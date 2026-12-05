package jidoraku.lelexue.dataplatform;

import java.time.Duration;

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
}
