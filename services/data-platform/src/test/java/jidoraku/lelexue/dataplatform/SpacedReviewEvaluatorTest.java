package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.time.Instant;
import java.util.List;
import org.junit.jupiter.api.Test;

/** gamification §9.1：间隔复习通过（3★）的判定。 */
class SpacedReviewEvaluatorTest {

    private static MasteryRule rule(int gapDays, int minCount) {
        return new MasteryRule("math", 3, null, MasteryRule.Metric.SPACED_REVIEW_PASS, null, minCount,
                WindowKind.ALL, gapDays);
    }

    private static AnswerAttempt at(String id, String iso, boolean correct) {
        return new AnswerAttempt(id, correct, null, Instant.parse(iso));
    }

    @Test
    void sameDayAnswersAreNotSpacedReviews() {
        // 同一天的两次作答（即使都答对）不算间隔复习
        List<AnswerAttempt> h = List.of(
                at("a1", "2026-11-22T09:00:00Z", true),
                at("a2", "2026-11-22T20:00:00Z", true));
        assertFalse(MasteryEvaluator.satisfied(rule(1, 1), h));
    }

    @Test
    void correctAnswerAfterGapCountsAsPass() {
        List<AnswerAttempt> h = List.of(
                at("a1", "2026-11-22T09:00:00Z", false),
                at("a2", "2026-11-29T09:00:00Z", true)); // 相隔 7 个自然日，答对
        assertTrue(MasteryEvaluator.satisfied(rule(7, 1), h));
    }

    @Test
    void wrongAnswerAfterGapDoesNotCount() {
        List<AnswerAttempt> h = List.of(
                at("a1", "2026-11-22T09:00:00Z", true),
                at("a2", "2026-11-29T09:00:00Z", false));
        assertFalse(MasteryEvaluator.satisfied(rule(7, 1), h));
    }

    @Test
    void gapIsMeasuredInUtcCalendarDays() {
        // 2026-11-22 23:50 UTC 与 2026-11-23 00:10 UTC：自然日差 1 天，间隔 2 天不满足
        List<AnswerAttempt> h = List.of(
                at("a1", "2026-11-22T23:50:00Z", true),
                at("a2", "2026-11-23T00:10:00Z", true));
        assertFalse(MasteryEvaluator.satisfied(rule(2, 1), h));
        assertEquals(1, MasteryEvaluator.spacedReviewPassCount(rule(1, 1), h));
    }

    @Test
    void gapIsComparedToPreviousAttemptNotFirst() {
        // 第 1 次与第 2 次隔 3 天（3 天间隔，答对计 1 次）；第 2 次与第 3 次隔 1 天（不计）
        List<AnswerAttempt> h = List.of(
                at("a1", "2026-11-01T09:00:00Z", true),
                at("a2", "2026-11-04T09:00:00Z", true),
                at("a3", "2026-11-05T09:00:00Z", true));
        assertEquals(1, MasteryEvaluator.spacedReviewPassCount(rule(3, 1), h));
    }

    @Test
    void needsMinCountPasses() {
        List<AnswerAttempt> h = List.of(
                at("a1", "2026-11-01T09:00:00Z", true),
                at("a2", "2026-11-08T09:00:00Z", true),
                at("a3", "2026-11-15T09:00:00Z", true));
        assertTrue(MasteryEvaluator.satisfied(rule(7, 2), h));
        assertFalse(MasteryEvaluator.satisfied(rule(7, 3), h));
    }

    @Test
    void gapUsesAllAttemptsButItemTypeDecidesPass() {
        // gap 按同一知识点的全部作答计算（#23）；只有 apply 作答可计为通过
        List<AnswerAttempt> h = List.of(
                new AnswerAttempt("a1", true, "apply", Instant.parse("2026-11-01T09:00:00Z")),
                new AnswerAttempt("a2", true, "recognize", Instant.parse("2026-11-08T09:00:00Z")),
                new AnswerAttempt("a3", true, "apply", Instant.parse("2026-11-09T09:00:00Z")),
                new AnswerAttempt("a4", true, "apply", Instant.parse("2026-11-16T09:00:00Z")));
        MasteryRule applyOnly = new MasteryRule("math", 3, "apply",
                MasteryRule.Metric.SPACED_REVIEW_PASS, null, 1, WindowKind.ALL, 7);
        // a3 距上一次作答（a2，recognize）仅 1 天，不计；a4 距 a3 相隔 7 天且 apply 答对，计 1 次
        assertEquals(1, MasteryEvaluator.spacedReviewPassCount(applyOnly, h));
        assertTrue(MasteryEvaluator.satisfied(applyOnly, h));
        MasteryRule applyTwice = new MasteryRule("math", 3, "apply",
                MasteryRule.Metric.SPACED_REVIEW_PASS, null, 2, WindowKind.ALL, 7);
        assertFalse(MasteryEvaluator.satisfied(applyTwice, h));
    }
}
