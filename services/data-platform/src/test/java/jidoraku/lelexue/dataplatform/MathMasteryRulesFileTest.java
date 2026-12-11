package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.math.BigDecimal;
import java.nio.file.Path;
import java.util.List;
import org.junit.jupiter.api.Test;

/** D-06a：mastery-rules/math.json 的格式审核（走与线上相同的 MasteryRuleLoader）。 */
class MathMasteryRulesFileTest {

    private static final Path FILE = Path.of("src/main/resources/mastery-rules/math.json");

    @Test
    void mathRulesFileLoadsAndMatchesAgreedValues() throws Exception {
        List<MasteryRule> rules = MasteryRuleLoader.load(FILE);
        assertEquals(3, rules.size());
        MasteryRule r = rules.get(0);
        assertEquals("math", r.subject());
        assertEquals(1, r.level());
        assertNull(r.itemType());
        assertEquals(MasteryRule.Metric.ACCURACY, r.metric());
        assertEquals(0, new BigDecimal("0.8").compareTo(r.threshold()));
        assertEquals(5, r.minCount());
        assertEquals(WindowKind.ALL, r.window());
    }

    /** D-06e：2★、3★ 按 MA-18 定稿（docs/product/math-2star-3star-draft.md 第二、三节）。 */
    @Test
    void mathRulesHaveTwoAndThreeStar() throws Exception {
        List<MasteryRule> rules = MasteryRuleLoader.load(FILE);
        MasteryRule two = rules.get(1);
        assertEquals(2, two.level());
        assertEquals("math.apply_choice", two.itemType());
        assertEquals(MasteryRule.Metric.ACCURACY, two.metric());
        assertEquals(0, new BigDecimal("0.8").compareTo(two.threshold()));
        assertEquals(5, two.minCount());
        assertEquals(WindowKind.ALL, two.window());
        MasteryRule three = rules.get(2);
        assertEquals(3, three.level());
        assertNull(three.itemType());
        assertEquals(MasteryRule.Metric.SPACED_REVIEW_PASS, three.metric());
        assertEquals(1, three.minCount());
        assertEquals(3, three.reviewGapDays());
    }
}
