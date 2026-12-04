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
        assertEquals(1, rules.size());
        MasteryRule r = rules.get(0);
        assertEquals("math", r.subject());
        assertEquals(1, r.level());
        assertNull(r.itemType());
        assertEquals(MasteryRule.Metric.ACCURACY, r.metric());
        assertEquals(0, new BigDecimal("0.8").compareTo(r.threshold()));
        assertEquals(5, r.minCount());
        assertEquals(WindowKind.ALL, r.window());
    }
}
