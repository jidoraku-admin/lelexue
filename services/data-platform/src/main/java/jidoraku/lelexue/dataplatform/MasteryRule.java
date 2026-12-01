package jidoraku.lelexue.dataplatform;

import java.math.BigDecimal;
import java.util.Objects;

/**
 * 掌握等级判定规则（gamification §9 / §9.1，共通 v1.1 格式）。数值由学科提供，不在共通代码中写死。
 *
 * <ul>
 *   <li>{@link Metric#ACCURACY}：正确率。需要 threshold（0–1）与 minCount；window 可为 ALL 或 ATTEMPT。</li>
 *   <li>{@link Metric#SPACED_REVIEW_PASS}：间隔复习通过（3★）。需要 reviewGapDays（≥1）与 minCount（通过次数）；
 *       threshold 不使用（必须为 null）；window 只支持 ALL。</li>
 * </ul>
 */
public record MasteryRule(
        String subject,
        int level,
        String itemType,
        Metric metric,
        BigDecimal threshold,
        int minCount,
        WindowKind window,
        Integer reviewGapDays) {

    public enum Metric { ACCURACY, SPACED_REVIEW_PASS }

    /** 正确率规则的便捷构造（v1 调用方保持不变）。 */
    public MasteryRule(String subject, int level, String itemType, BigDecimal threshold, int minCount,
                       WindowKind window) {
        this(subject, level, itemType, Metric.ACCURACY, threshold, minCount, window, null);
    }

    public MasteryRule {
        Objects.requireNonNull(subject, "subject");
        Objects.requireNonNull(metric, "metric");
        Objects.requireNonNull(window, "window");
        if (level < 1 || level > 3) {
            throw new IllegalArgumentException("level 必须为 1、2 或 3: " + level);
        }
        if (minCount < 1) {
            throw new IllegalArgumentException("minCount 必须大于 0: " + minCount);
        }
        switch (metric) {
            case ACCURACY -> {
                Objects.requireNonNull(threshold, "threshold");
                if (threshold.signum() < 0 || threshold.compareTo(BigDecimal.ONE) > 0) {
                    throw new IllegalArgumentException("threshold 必须在 0–1 之间: " + threshold);
                }
                if (reviewGapDays != null) {
                    throw new IllegalArgumentException("metric=accuracy 不使用 reviewGapDays");
                }
            }
            case SPACED_REVIEW_PASS -> {
                if (threshold != null) {
                    throw new IllegalArgumentException("metric=spaced_review_pass 不使用 threshold");
                }
                if (reviewGapDays == null || reviewGapDays < 1) {
                    throw new IllegalArgumentException("metric=spaced_review_pass 需要 reviewGapDays ≥ 1");
                }
                if (window != WindowKind.ALL) {
                    throw new IllegalArgumentException("metric=spaced_review_pass 只支持 window=all");
                }
            }
        }
    }
}
