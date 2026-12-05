package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.math.BigDecimal;
import java.nio.file.Path;
import java.util.List;
import org.junit.jupiter.api.Test;

/** D-06b：apps/chinese/mastery-rules/chinese.json 的格式审核（走与线上相同的 MasteryRuleLoader）。 */
class ChineseMasteryRulesFileTest {

    private static final Path FILE = Path.of("../../apps/chinese/mastery-rules/chinese.json");

    @Test
    void chineseRulesFileLoadsAndMatchesAgreedValues() throws Exception {
        List<MasteryRule> rules = MasteryRuleLoader.load(FILE);
        assertEquals(3, rules.size());

        MasteryRule r1 = rules.get(0);
        assertEquals("chinese", r1.subject());
        assertEquals(1, r1.level());
        assertNull(r1.itemType());
        assertEquals(MasteryRule.Metric.ACCURACY, r1.metric());
        assertEquals(0, new BigDecimal("0.8").compareTo(r1.threshold()));
        assertEquals(5, r1.minCount());
        assertEquals(WindowKind.ALL, r1.window());

        MasteryRule r2 = rules.get(1);
        assertEquals(2, r2.level());
        assertEquals("application", r2.itemType());
        assertEquals(MasteryRule.Metric.ACCURACY, r2.metric());
        assertEquals(0, new BigDecimal("0.85").compareTo(r2.threshold()));
        assertEquals(6, r2.minCount());
        assertEquals(WindowKind.ATTEMPT, r2.window());

        MasteryRule r3 = rules.get(2);
        assertEquals(3, r3.level());
        assertEquals(MasteryRule.Metric.SPACED_REVIEW_PASS, r3.metric());
        assertNull(r3.threshold());
        assertEquals(2, r3.minCount());
        assertEquals(7, r3.reviewGapDays());
        assertEquals(WindowKind.ALL, r3.window());
    }
}
