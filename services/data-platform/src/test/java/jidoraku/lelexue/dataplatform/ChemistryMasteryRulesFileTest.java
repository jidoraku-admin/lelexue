package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.math.BigDecimal;
import java.nio.file.Path;
import java.util.List;
import org.junit.jupiter.api.Test;

/** D-06d：mastery-rules/chemistry.json 的格式审核（1★、2★；数值取自 apps/chemistry ChemistryScoring，3★ 见 D-25）。 */
class ChemistryMasteryRulesFileTest {

    private static final Path FILE = Path.of("src/main/resources/mastery-rules/chemistry.json");

    @Test
    void chemistryRulesFileLoadsAndMatchesAgreedValues() throws Exception {
        List<MasteryRule> rules = MasteryRuleLoader.load(FILE);
        assertEquals(3, rules.size());
        for (int i = 0; i < 2; i++) {
            MasteryRule r = rules.get(i);
            assertEquals("chemistry", r.subject());
            assertEquals(i + 1, r.level());
            assertNull(r.itemType());
            assertEquals(MasteryRule.Metric.ACCURACY, r.metric());
            assertEquals(0, new BigDecimal("0.8").compareTo(r.threshold()));
            assertEquals(5, r.minCount());
            assertEquals(WindowKind.ALL, r.window());
        }
        MasteryRule r3 = rules.get(2);
        assertEquals("chemistry", r3.subject());
        assertEquals(3, r3.level());
        assertEquals(MasteryRule.Metric.SPACED_REVIEW_PASS, r3.metric());
        assertEquals(2, r3.minCount());
        assertEquals(WindowKind.ALL, r3.window());
        assertEquals(3, r3.reviewGapDays());
    }
}
