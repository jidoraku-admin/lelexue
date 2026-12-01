package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.math.BigDecimal;
import org.junit.jupiter.api.Test;

class MasteryRuleTest {

    @Test
    void level3IsAllowedForSpacedReview() {
        MasteryRule r = new MasteryRule("math", 3, null, MasteryRule.Metric.SPACED_REVIEW_PASS, null, 2,
                WindowKind.ALL, 7);
        assertEquals(3, r.level());
    }

    @Test
    void levelOutsideOneToThreeIsRejected() {
        assertThrows(IllegalArgumentException.class,
                () -> new MasteryRule("math", 4, null, new BigDecimal("0.8"), 5, WindowKind.ALL));
    }

    @Test
    void thresholdMustBeBetweenZeroAndOne() {
        assertThrows(IllegalArgumentException.class,
                () -> new MasteryRule("math", 1, null, new BigDecimal("1.5"), 5, WindowKind.ALL));
        assertThrows(IllegalArgumentException.class,
                () -> new MasteryRule("math", 1, null, new BigDecimal("-0.1"), 5, WindowKind.ALL));
    }

    @Test
    void minCountMustBePositive() {
        assertThrows(IllegalArgumentException.class,
                () -> new MasteryRule("math", 1, null, new BigDecimal("0.8"), 0, WindowKind.ALL));
    }

    @Test
    void spacedReviewNeedsGapAndNoThreshold() {
        assertThrows(IllegalArgumentException.class, () -> new MasteryRule("math", 3, null,
                MasteryRule.Metric.SPACED_REVIEW_PASS, null, 2, WindowKind.ALL, null));
        assertThrows(IllegalArgumentException.class, () -> new MasteryRule("math", 3, null,
                MasteryRule.Metric.SPACED_REVIEW_PASS, null, 2, WindowKind.ALL, 0));
        assertThrows(IllegalArgumentException.class, () -> new MasteryRule("math", 3, null,
                MasteryRule.Metric.SPACED_REVIEW_PASS, new BigDecimal("0.8"), 2, WindowKind.ALL, 7));
    }

    @Test
    void spacedReviewOnlySupportsWindowAll() {
        assertThrows(IllegalArgumentException.class, () -> new MasteryRule("math", 3, null,
                MasteryRule.Metric.SPACED_REVIEW_PASS, null, 2, WindowKind.ATTEMPT, 7));
    }

    @Test
    void accuracyRuleRejectsReviewGap() {
        assertThrows(IllegalArgumentException.class, () -> new MasteryRule("math", 1, null,
                MasteryRule.Metric.ACCURACY, new BigDecimal("0.8"), 5, WindowKind.ALL, 7));
    }
}
