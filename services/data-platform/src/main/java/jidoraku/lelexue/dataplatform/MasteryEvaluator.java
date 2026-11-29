package jidoraku.lelexue.dataplatform;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Objects;
import java.util.stream.Collectors;

/** 纯函数判定：给定规则与按时间升序的作答历史，判断是否满足规则。 */
public final class MasteryEvaluator {

    private MasteryEvaluator() {
    }

    public static boolean satisfied(MasteryRule rule, List<AnswerAttempt> chronological) {
        Objects.requireNonNull(rule, "rule");
        if (rule.metric() == MasteryRule.Metric.SPACED_REVIEW_PASS) {
            // 间隔按同一知识点的全部作答计算；itemType 只决定哪些作答可计为通过（#23 确认）
            return spacedReviewPassCount(rule, chronological) >= rule.minCount();
        }

        List<AnswerAttempt> filtered = chronological.stream()
                .filter(a -> rule.itemType() == null || rule.itemType().equals(a.itemType()))
                .collect(Collectors.toList());

        List<AnswerAttempt> window;
        if (rule.window() == WindowKind.ATTEMPT) {
            if (filtered.size() < rule.minCount()) {
                return false;
            }
            window = filtered.subList(filtered.size() - rule.minCount(), filtered.size());
        } else {
            window = filtered;
        }
        int n = window.size();
        if (n < rule.minCount()) {
            return false;
        }
        long correct = window.stream().filter(AnswerAttempt::correct).count();
        // 用 BigDecimal 比较，避免浮点误差：correct / n >= threshold
        return BigDecimal.valueOf(correct).compareTo(rule.threshold().multiply(BigDecimal.valueOf(n))) >= 0;
    }

    /**
     * 间隔复习通过次数（gamification §9.1）：作答距同一知识点的上一次作答（不按 itemType 过滤）≥ reviewGapDays
     * 个自然日（UTC），且本次作答的 itemType 符合规则、答对，计为 1 次通过。没有上一次作答的不算间隔复习。
     */
    static long spacedReviewPassCount(MasteryRule rule, List<AnswerAttempt> chronological) {
        long passes = 0;
        LocalDate previousDay = null;
        for (AnswerAttempt a : chronological) {
            LocalDate day = a.answeredAt().atZone(ZoneOffset.UTC).toLocalDate();
            boolean itemMatches = rule.itemType() == null || rule.itemType().equals(a.itemType());
            if (previousDay != null
                    && ChronoUnit.DAYS.between(previousDay, day) >= rule.reviewGapDays()
                    && itemMatches
                    && a.correct()) {
                passes++;
            }
            previousDay = day;
        }
        return passes;
    }
}
