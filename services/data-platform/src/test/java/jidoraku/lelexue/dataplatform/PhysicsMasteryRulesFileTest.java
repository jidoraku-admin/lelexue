package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.math.BigDecimal;
import java.nio.file.Path;
import java.util.List;
import org.junit.jupiter.api.Test;

/** D-06c：apps/physics/mastery-rules/physics.json 的格式审核（走与线上相同的 MasteryRuleLoader）。 */
class PhysicsMasteryRulesFileTest {

    private static final Path FILE = Path.of("../../apps/physics/mastery-rules/physics.json");

    @Test
    void physicsRulesFileLoadsAndMatchesAgreedValues() throws Exception {
        List<MasteryRule> rules = MasteryRuleLoader.load(FILE);
        assertEquals(2, rules.size());

        MasteryRule r1 = rules.get(0);
        assertEquals("physics", r1.subject());
        assertEquals(1, r1.level());
        assertNull(r1.itemType());
        assertEquals(MasteryRule.Metric.ACCURACY, r1.metric());
        assertEquals(0, new BigDecimal("0.8").compareTo(r1.threshold()));
        assertEquals(5, r1.minCount());
        assertEquals(WindowKind.ALL, r1.window());

        MasteryRule r3 = rules.get(1);
        assertEquals("physics", r3.subject());
        assertEquals(3, r3.level());
        assertEquals(MasteryRule.Metric.SPACED_REVIEW_PASS, r3.metric());
        assertEquals(2, r3.minCount());
        assertEquals(WindowKind.ALL, r3.window());
        assertEquals(3, r3.reviewGapDays());
    }
}
