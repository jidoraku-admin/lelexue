package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.math.BigDecimal;
import java.nio.file.Path;
import java.util.List;
import org.junit.jupiter.api.Test;

/** D-23：mastery-rules/english.json 的格式审核（数值取自 apps/english mastery_rules.dart，英语 10.1–10.3）。 */
class EnglishMasteryRulesFileTest {

    private static final Path FILE = Path.of("src/main/resources/mastery-rules/english.json");

    @Test
    void englishRulesFileLoadsAndMatchesAgreedValues() throws Exception {
        List<MasteryRule> rules = MasteryRuleLoader.load(FILE);
        assertEquals(1, rules.size());
        MasteryRule r = rules.get(0);
        assertEquals("english", r.subject());
        assertEquals(2, r.level());
        assertEquals("use", r.itemType());
        assertEquals(MasteryRule.Metric.ACCURACY, r.metric());
        assertEquals(0, new BigDecimal("0.8").compareTo(r.threshold()));
        assertEquals(5, r.minCount());
        assertEquals(WindowKind.ALL, r.window());
    }
}
